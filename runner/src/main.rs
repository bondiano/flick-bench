//! `flick-bench`: generate inputs, build, run and measure the corpus.
//!
//! ```text
//! flick-bench gen    [--scale S,...] [--task T,...]
//! flick-bench build  [--lang L,...]  [--task T,...]
//! flick-bench run    [--scale S,...] [--lang L,...] [--level idiomatic|fast] [--task T,...] [--threads 1,2,N]
//!                    [--min-runs 3] [--max-runs 10] [--budget-secs 20] [--timeout-secs 300]
//!                    [--all-variants] [--out results/local.json]
//! flick-bench check  [--lang L,...] [--task T,...]   one run per program at `check` scale
//! flick-bench expect [--scale S,...] [--task T,...]  record Rust answers in expected.toml
//! flick-bench toolchains
//! ```

mod inputs;
mod langs;
mod measure;
mod prng;
mod report;
mod run;
mod task;

use std::collections::{BTreeMap, BTreeSet};
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, ExitCode};
use std::time::Duration;

use langs::Toolchains;
use task::Task;

struct Args {
    command: String,
    flags: BTreeMap<String, String>,
}

fn parse_args() -> Result<Args, String> {
    let mut it = std::env::args().skip(1);
    let command = it
        .next()
        .ok_or("usage: flick-bench <gen|build|run|check|expect|toolchains> [flags]")?;
    let mut flags = BTreeMap::new();
    while let Some(arg) = it.next() {
        let key = arg
            .strip_prefix("--")
            .ok_or_else(|| format!("unexpected argument `{arg}`"))?;
        let value = if key == "all-variants" {
            "true".to_owned()
        } else {
            it.next().ok_or_else(|| format!("--{key} needs a value"))?
        };
        flags.insert(key.to_owned(), value);
    }
    Ok(Args { command, flags })
}

fn list(flags: &BTreeMap<String, String>, key: &str) -> Option<Vec<String>> {
    flags.get(key).map(|v| {
        v.split(',')
            .map(str::trim)
            .filter(|s| !s.is_empty())
            .map(str::to_owned)
            .collect()
    })
}

fn num<T: std::str::FromStr>(
    flags: &BTreeMap<String, String>,
    key: &str,
    default: T,
) -> Result<T, String> {
    flags.get(key).map_or(Ok(default), |v| {
        v.parse().map_err(|_| format!("--{key}: bad number `{v}`"))
    })
}

fn find_root() -> Result<PathBuf, String> {
    if let Some(root) = std::env::var_os("FLICK_BENCH_ROOT") {
        return Ok(PathBuf::from(root));
    }
    let mut dir = std::env::current_dir().map_err(|e| e.to_string())?;
    loop {
        if dir.join("tasks").is_dir() && dir.join("runner").is_dir() {
            return Ok(dir);
        }
        if !dir.pop() {
            return Err("run inside the flick-bench repository or set FLICK_BENCH_ROOT".into());
        }
    }
}

/// The tasks named by `--task` (default all), then every `n`-th of them from
/// `i` when `--shard i/n` splits a run across jobs.
fn selected<'a>(
    tasks: &'a [Task],
    flags: &BTreeMap<String, String>,
) -> Result<Vec<&'a Task>, String> {
    let want = list(flags, "task");
    let shard = match flags.get("shard") {
        None => (0, 1),
        Some(s) => s
            .split_once('/')
            .and_then(|(i, n)| Some((i.parse::<usize>().ok()?, n.parse::<usize>().ok()?)))
            .filter(|&(i, n)| i < n)
            .ok_or_else(|| format!("bad shard `{s}`: expected i/n with i < n"))?,
    };
    Ok(tasks
        .iter()
        .filter(|t| want.as_ref().is_none_or(|w| w.contains(&t.id)))
        .enumerate()
        .filter(|(k, _)| k % shard.1 == shard.0)
        .map(|(_, t)| t)
        .collect())
}

fn generate(root: &Path, tasks: &[&Task], scales: &[String]) -> Result<(), String> {
    for task in tasks {
        for scale in scales
            .iter()
            .filter(|s| *s != "local" && task.scales.contains_key(*s))
        {
            inputs::generate(task, scale, &task.input_path(root, scale))?;
        }
    }
    Ok(())
}

fn build(
    root: &Path,
    tasks: &[&Task],
    tools: &Toolchains,
    langs: Option<&Vec<String>>,
) -> Result<(), String> {
    let wanted = |lang: &str| langs.is_none_or(|ls| ls.iter().any(|l| l == lang));
    if wanted("rust") && tools.has("rust") {
        let ok = Command::new("cargo")
            .current_dir(root)
            .args(["build", "--release", "--workspace", "--bins", "--quiet"])
            .status()
            .map_err(|e| e.to_string())?
            .success();
        if !ok {
            return Err("cargo build failed".into());
        }
    }
    let mut done = BTreeSet::new();
    for task in tasks {
        for imp in langs::discover(task) {
            if !wanted(imp.lang)
                || !tools.has(imp.lang)
                || !done.insert((imp.task.clone(), imp.lang, imp.level))
            {
                continue;
            }
            eprintln!("build {} {}/{}", imp.task, imp.lang, imp.level);
            langs::build(&imp, root, tools)?;
        }
    }
    Ok(())
}

fn main() -> ExitCode {
    match real_main() {
        Ok(code) => code,
        Err(e) => {
            eprintln!("error: {e}");
            ExitCode::FAILURE
        }
    }
}

fn real_main() -> Result<ExitCode, String> {
    let args = parse_args()?;
    let root = find_root()?;
    let all = task::load_all(&root)?;
    let tasks = selected(&all, &args.flags)?;
    let langs = list(&args.flags, "lang");
    let default_scales = if args.command == "check" {
        "check"
    } else {
        "bench"
    };
    let scales = list(&args.flags, "scale").unwrap_or_else(|| vec![default_scales.to_owned()]);
    match args.command.as_str() {
        "gen" => generate(&root, &tasks, &scales)?,
        "toolchains" => {
            let tools = Toolchains::detect();
            println!(
                "{}",
                serde_json::to_string_pretty(&tools.versions).map_err(|e| e.to_string())?
            );
        }
        "build" => build(&root, &tasks, &Toolchains::detect(), langs.as_ref())?,
        "run" | "check" | "expect" => {
            let tools = Toolchains::detect();
            let check = args.command == "check";
            let expect = args.command == "expect";
            let langs = if expect {
                Some(vec!["rust".to_owned()])
            } else {
                langs
            };
            generate(&root, &tasks, &scales)?;
            build(&root, &tasks, &tools, langs.as_ref())?;
            let cores = std::thread::available_parallelism().map_or(1, |n| n.get() as u32);
            let threads = list(&args.flags, "threads")
                .map(|ts| {
                    ts.iter()
                        .map(|t| {
                            if t == "N" {
                                Ok(cores)
                            } else {
                                t.parse().map_err(|_| format!("bad thread count `{t}`"))
                            }
                        })
                        .collect::<Result<Vec<u32>, String>>()
                })
                .transpose()?
                .unwrap_or_else(|| {
                    let mut ts = vec![1, 2, cores];
                    ts.dedup();
                    ts
                });
            let one = check || expect;
            let opts = run::Options {
                scales: scales.clone(),
                langs,
                levels: list(&args.flags, "level"),
                min_runs: if one {
                    1
                } else {
                    num(&args.flags, "min-runs", 3)?
                },
                max_runs: if one {
                    1
                } else {
                    num(&args.flags, "max-runs", 10)?
                },
                budget: Duration::from_secs(num(&args.flags, "budget-secs", 20)?),
                timeout: Duration::from_secs(num(&args.flags, "timeout-secs", 300)?),
                threads: if one { vec![1] } else { threads },
                all_variants: args.flags.contains_key("all-variants"),
            };
            let mut rows = Vec::new();
            for task in &tasks {
                for scale in opts
                    .scales
                    .iter()
                    .filter(|s| *s == "local" || task.scales.contains_key(*s))
                {
                    let measured = run::run_task(&root, task, &tools, &opts, scale, &rows);
                    rows.extend(measured);
                }
            }
            if expect {
                for task in &tasks {
                    let mut answers = task.expected();
                    answers.extend(run::reference_answers(
                        rows.iter().filter(|r| r.task == task.id),
                    ));
                    let text = toml::to_string(&answers).map_err(|e| e.to_string())?;
                    fs::write(task.dir.join("expected.toml"), text).map_err(|e| e.to_string())?;
                }
            }
            let ns = report::ns_per_instr(&rows);
            let doc = report::Report {
                schema: 1,
                unix_time: report::now(),
                commit: report::commit(),
                machine: report::machine(),
                toolchains: &tools,
                tasks: tasks
                    .iter()
                    .map(|t| report::TaskMeta {
                        id: t.id.clone(),
                        class: t.class.clone(),
                        title: t.title.clone(),
                        source: t.source.clone(),
                        fast_same_as_idiomatic: t.fast_same_as_idiomatic.clone(),
                    })
                    .collect(),
                rows: &rows,
                vm_ns_per_instr: ns.clone(),
            };
            let out = args
                .flags
                .get("out")
                .map_or_else(|| root.join("results/local.json"), PathBuf::from);
            if let Some(dir) = out.parent() {
                fs::create_dir_all(dir).map_err(|e| e.to_string())?;
            }
            fs::write(
                &out,
                serde_json::to_string_pretty(&doc).map_err(|e| e.to_string())?,
            )
            .map_err(|e| e.to_string())?;
            let md = report::markdown(&rows, &ns);
            fs::write(out.with_extension("md"), &md).map_err(|e| e.to_string())?;
            println!("{md}");
            // A slow implementation timing out at a bench scale is a result, not
            // an error; at the check scale every program must finish.
            let bad = rows
                .iter()
                .filter(|r| match r.status.as_str() {
                    "wrong" | "failed" => true,
                    "timeout" => one,
                    _ => false,
                })
                .count();
            if bad > 0 {
                eprintln!("{bad} program(s) wrong, failed or timed out");
                return Ok(ExitCode::FAILURE);
            }
        }
        other => return Err(format!("unknown command `{other}`")),
    }
    Ok(ExitCode::SUCCESS)
}
