//! Runs implementations interleaved, checks their answers and summarizes the
//! samples of each (task, scale, implementation, threads).

use std::collections::BTreeMap;
use std::path::Path;
use std::time::Duration;

use serde::Serialize;

use crate::langs::{self, Impl, Toolchains};
use crate::measure::{self, Outcome, Sample};
use crate::task::Task;

pub struct Options {
    pub scales: Vec<String>,
    pub langs: Option<Vec<String>>,
    /// Only these levels (`idiomatic`, `fast`); all when `None`.
    pub levels: Option<Vec<String>>,
    pub min_runs: usize,
    pub max_runs: usize,
    /// Stop adding runs to a variant once its runs took this long in total.
    pub budget: Duration,
    pub timeout: Duration,
    pub threads: Vec<u32>,
    /// Also run the slow reference tier outside the `check` scale.
    pub all_variants: bool,
}

#[derive(Debug, Serialize)]
pub struct Row {
    pub task: String,
    pub class: String,
    pub scale: String,
    pub lang: String,
    pub level: String,
    pub variant: String,
    pub threads: Option<u32>,
    /// `ok`, `wrong`, `failed`, `timeout`, `skipped` or `unverified`.
    pub status: String,
    pub note: String,
    pub answer: String,
    pub runs: Vec<Sample>,
    pub min_cpu_ms: Option<f64>,
    pub min_wall_ms: Option<f64>,
    pub median_wall_ms: Option<f64>,
    /// (median - min) / min of the headline time.
    pub spread: Option<f64>,
    /// `--stats-json` counters of a Flick VM variant.
    pub vm_stats: Option<serde_json::Value>,
}

struct Entry {
    imp: Impl,
    threads: Option<u32>,
    row: Row,
    spent: Duration,
    done: bool,
}

fn normalize(text: &str) -> String {
    text.replace("\r\n", "\n").trim().to_owned()
}

fn skipped(
    task: &Task,
    scale: &str,
    imp: &Impl,
    threads: Option<u32>,
    status: &str,
    note: String,
) -> Row {
    Row {
        task: task.id.clone(),
        class: task.class.clone(),
        scale: scale.to_owned(),
        lang: imp.lang.into(),
        level: imp.level.into(),
        variant: imp.variant.into(),
        threads,
        status: status.into(),
        note,
        answer: String::new(),
        runs: Vec::new(),
        min_cpu_ms: None,
        min_wall_ms: None,
        median_wall_ms: None,
        spread: None,
        vm_stats: None,
    }
}

/// `earlier` holds the rows of scales already measured in this invocation: an
/// implementation that timed out on one of them is not run again.
pub fn run_task(
    root: &Path,
    task: &Task,
    tools: &Toolchains,
    opts: &Options,
    scale: &str,
    earlier: &[Row],
) -> Vec<Row> {
    let input = task.input_path(root, scale);
    let expected = task.expected().get(scale).map(|s| normalize(s));
    let thread_counts: Vec<Option<u32>> = if task.is_threaded() {
        opts.threads.iter().map(|&t| Some(t)).collect()
    } else {
        vec![None]
    };
    let mut entries = Vec::new();
    let mut rows = Vec::new();
    for imp in langs::discover(task) {
        if opts
            .langs
            .as_ref()
            .is_some_and(|ls| !ls.iter().any(|l| l == imp.lang))
        {
            continue;
        }
        if opts
            .levels
            .as_ref()
            .is_some_and(|ls| !ls.iter().any(|l| l == imp.level))
        {
            continue;
        }
        for &threads in &thread_counts {
            if !tools.has(imp.lang) {
                rows.push(skipped(
                    task,
                    scale,
                    &imp,
                    threads,
                    "skipped",
                    format!("no {} toolchain", imp.lang),
                ));
            } else if imp.variant == "vm-reference" && scale != "check" && !opts.all_variants {
                continue;
            } else if let Some(t) = earlier.iter().find(|r| {
                r.status == "timeout"
                    && r.task == task.id
                    && r.lang == imp.lang
                    && r.level == imp.level
                    && r.variant == imp.variant
                    && r.threads == threads
            }) {
                rows.push(skipped(
                    task,
                    scale,
                    &imp,
                    threads,
                    "timeout",
                    format!("timed out at scale {}", t.scale),
                ));
            } else if imp.lang == "lua" && threads.is_some_and(|t| t > 1) {
                rows.push(skipped(
                    task,
                    scale,
                    &imp,
                    threads,
                    "skipped",
                    "Lua has no threads".into(),
                ));
            } else {
                let row = skipped(task, scale, &imp, threads, "ok", String::new());
                entries.push(Entry {
                    imp: imp.clone(),
                    threads,
                    row,
                    spent: Duration::ZERO,
                    done: false,
                });
            }
        }
    }
    if !input.exists() {
        for e in entries {
            rows.push(Row {
                status: "skipped".into(),
                note: format!("no input {}", input.display()),
                ..e.row
            });
        }
        return rows;
    }
    let mut round = 0;
    while entries.iter().any(|e| !e.done) {
        let n = entries.len();
        for k in 0..n {
            let e = &mut entries[(k + round) % n];
            if e.done {
                continue;
            }
            let cmd = langs::command(&e.imp, root, tools, &input, e.threads, false);
            eprintln!("  {} {} {:?}", task.id, e.imp.key(), e.threads.unwrap_or(1));
            match measure::run(cmd, opts.timeout) {
                Outcome::Exited {
                    code,
                    stdout,
                    stderr,
                    sample,
                } => {
                    if code != 0 {
                        e.row.status = "failed".into();
                        e.row.note = tail(&stderr);
                        e.done = true;
                        continue;
                    }
                    let answer = normalize(&stdout);
                    if e.row.runs.is_empty() {
                        e.row.answer = answer.clone();
                        match &expected {
                            Some(want) if *want != answer => {
                                e.row.status = "wrong".into();
                                e.row.note = format!("expected `{want}`");
                            }
                            None => e.row.status = "unverified".into(),
                            _ => {}
                        }
                    } else if answer != e.row.answer {
                        e.row.status = "wrong".into();
                        e.row.note = "answer changed between runs".into();
                    }
                    e.spent += Duration::from_secs_f64(sample.wall_ms / 1e3);
                    e.row.runs.push(sample);
                    let runs = e.row.runs.len();
                    e.done = e.row.status == "wrong"
                        || runs >= opts.max_runs
                        || (runs >= opts.min_runs && e.spent >= opts.budget);
                }
                Outcome::TimedOut => {
                    e.row.status = "timeout".into();
                    e.done = true;
                }
                Outcome::SpawnFailed(msg) => {
                    e.row.status = "failed".into();
                    e.row.note = msg;
                    e.done = true;
                }
            }
        }
        round += 1;
    }
    for mut e in entries {
        summarize(&mut e.row, task.is_threaded());
        if langs::has_vm_stats(&e.imp) && matches!(e.row.status.as_str(), "ok" | "unverified") {
            let cmd = langs::command(&e.imp, root, tools, &input, e.threads, true);
            if let Outcome::Exited { stderr, .. } = measure::run(cmd, opts.timeout) {
                e.row.vm_stats = stderr
                    .lines()
                    .rev()
                    .find_map(|l| serde_json::from_str(l).ok());
            }
        }
        rows.push(e.row);
    }
    rows
}

fn tail(text: &str) -> String {
    let lines: Vec<&str> = text.lines().collect();
    lines[lines.len().saturating_sub(8)..].join("\n")
}

fn summarize(row: &mut Row, threaded: bool) {
    if row.runs.is_empty() {
        return;
    }
    let mut cpu: Vec<f64> = row.runs.iter().map(|s| s.cpu_ms).collect();
    let mut wall: Vec<f64> = row.runs.iter().map(|s| s.wall_ms).collect();
    cpu.sort_by(f64::total_cmp);
    wall.sort_by(f64::total_cmp);
    row.min_cpu_ms = Some(cpu[0]);
    row.min_wall_ms = Some(wall[0]);
    row.median_wall_ms = Some(wall[wall.len() / 2]);
    // Multi-threaded tasks are judged by wall time, others by CPU time.
    let head = if threaded { &wall } else { &cpu };
    if head[0] > 0.0 {
        row.spread = Some((head[head.len() / 2] - head[0]) / head[0]);
    }
}

/// Answers of the Rust implementations, used to fill `expected.toml`.
pub fn reference_answers<'a>(rows: impl Iterator<Item = &'a Row>) -> BTreeMap<String, String> {
    rows.filter(|r| r.lang == "rust" && r.level == "idiomatic" && !r.answer.is_empty())
        .map(|r| (r.scale.clone(), r.answer.clone()))
        .collect()
}
