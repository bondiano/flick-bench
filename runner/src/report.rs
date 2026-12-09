//! Result files: one JSON document per run plus a Markdown summary.

use std::collections::BTreeMap;
use std::fmt::Write as _;
use std::process::Command;
use std::time::{SystemTime, UNIX_EPOCH};

use serde::Serialize;

use crate::langs::Toolchains;
use crate::run::Row;

#[derive(Serialize)]
pub struct Machine {
    pub os: &'static str,
    pub arch: &'static str,
    pub cpu: String,
    pub cores: usize,
    pub runner: String,
}

#[derive(Serialize)]
pub struct TaskMeta {
    pub id: String,
    pub class: String,
    pub title: String,
    pub source: String,
    pub fast_same_as_idiomatic: Vec<String>,
}

#[derive(Serialize)]
pub struct Report<'a> {
    pub schema: u32,
    pub unix_time: u64,
    pub commit: String,
    pub machine: Machine,
    pub toolchains: &'a Toolchains,
    pub tasks: Vec<TaskMeta>,
    pub rows: &'a [Row],
    /// Flick VM nanoseconds per dispatched instruction, from the slope
    /// between the `bench` and `bench2` scales (cancels startup and image load).
    pub vm_ns_per_instr: BTreeMap<String, f64>,
}

fn cpu_model() -> String {
    let lscpu = || {
        let out = Command::new("lscpu").output().ok()?;
        String::from_utf8_lossy(&out.stdout)
            .lines()
            .find(|l| l.trim_start().starts_with("Model name"))
            .and_then(|l| l.split(':').nth(1))
            .map(str::to_owned)
    };
    let text = if cfg!(target_os = "linux") {
        // ARM kernels have no `model name` line; lscpu knows the core.
        std::fs::read_to_string("/proc/cpuinfo")
            .ok()
            .and_then(|t| {
                t.lines()
                    .find(|l| l.starts_with("model name"))
                    .and_then(|l| l.split(':').nth(1))
                    .map(str::to_owned)
            })
            .or_else(lscpu)
    } else if cfg!(target_os = "macos") {
        Command::new("sysctl")
            .args(["-n", "machdep.cpu.brand_string"])
            .output()
            .ok()
            .map(|o| String::from_utf8_lossy(&o.stdout).into_owned())
    } else {
        std::env::var("PROCESSOR_IDENTIFIER").ok()
    };
    text.map(|t| t.trim().to_owned())
        .filter(|t| !t.is_empty())
        .unwrap_or_else(|| "unknown".into())
}

pub fn machine() -> Machine {
    Machine {
        os: std::env::consts::OS,
        arch: std::env::consts::ARCH,
        cpu: cpu_model(),
        cores: std::thread::available_parallelism().map_or(1, |n| n.get()),
        runner: std::env::var("RUNNER_LABEL").unwrap_or_else(|_| "local".into()),
    }
}

pub fn now() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_or(0, |d| d.as_secs())
}

pub fn commit() -> String {
    std::env::var("GITHUB_SHA").ok().unwrap_or_else(|| {
        Command::new("git")
            .args(["rev-parse", "--short", "HEAD"])
            .output()
            .ok()
            .map(|o| String::from_utf8_lossy(&o.stdout).trim().to_owned())
            .unwrap_or_default()
    })
}

/// ns per instruction for every Flick interpreter row measured at both scales
/// of a pair (`small`/`small2` or `bench`/`bench2`): the slope cancels startup,
/// image loading and std initialization.
pub fn ns_per_instr(rows: &[Row]) -> BTreeMap<String, f64> {
    let dispatches = |r: &Row| {
        r.vm_stats
            .as_ref()?
            .get("instructions_dispatched")?
            .as_f64()
    };
    let mut out = BTreeMap::new();
    for a in rows
        .iter()
        .filter(|r| r.variant == "vm-interp" && matches!(r.scale.as_str(), "small" | "bench"))
    {
        let Some(b) = rows.iter().find(|r| {
            r.variant == a.variant
                && r.scale == format!("{}2", a.scale)
                && r.task == a.task
                && r.level == a.level
                && r.threads == a.threads
        }) else {
            continue;
        };
        if let (Some(ca), Some(cb), Some(da), Some(db)) =
            (a.min_cpu_ms, b.min_cpu_ms, dispatches(a), dispatches(b))
            && db > da
        {
            out.insert(
                format!("{}/{}@{}", a.task, a.level, a.scale),
                (cb - ca) * 1e6 / (db - da),
            );
        }
    }
    out
}

fn headline(r: &Row) -> Option<f64> {
    // Windows counts CPU time in 15.6 ms ticks: below a second that is noise.
    if r.threads.is_some() || r.runs.iter().any(|s| s.cpu_coarse) {
        r.min_wall_ms
    } else {
        r.min_cpu_ms
    }
}

/// A Markdown table per (task, scale) with ratios to Rust of the same level.
pub fn markdown(rows: &[Row], ns: &BTreeMap<String, f64>) -> String {
    let mut out = String::new();
    let mut groups: BTreeMap<(String, String), Vec<&Row>> = BTreeMap::new();
    for r in rows {
        groups
            .entry((r.task.clone(), r.scale.clone()))
            .or_default()
            .push(r);
    }
    for ((task, scale), group) in groups {
        let _ = writeln!(out, "\n### {task} ({scale})\n");
        let _ = writeln!(
            out,
            "| implementation | threads | status | time ms | × Rust | spread | RSS MiB |"
        );
        let _ = writeln!(out, "|-|-|-|-|-|-|-|");
        for r in &group {
            let base = group
                .iter()
                .find(|b| b.lang == "rust" && b.level == r.level && b.threads == r.threads)
                .and_then(|b| headline(b));
            let time = headline(r);
            let ratio = match (time, base) {
                (Some(t), Some(b)) if b > 0.0 => format!("{:.2}", t / b),
                _ => "—".into(),
            };
            let rss = r
                .runs
                .iter()
                .map(|s| s.max_rss_kib)
                .max()
                .map_or("—".into(), |k| format!("{:.1}", k as f64 / 1024.0));
            let _ = writeln!(
                out,
                "| {}/{}/{} | {} | {}{} | {} | {} | {} | {} |",
                r.lang,
                r.level,
                r.variant,
                r.threads.map_or("—".into(), |t| t.to_string()),
                r.status,
                if r.note.is_empty() {
                    String::new()
                } else {
                    format!(" ({})", r.note.lines().next().unwrap_or(""))
                },
                time.map_or("—".into(), |t| format!("{t:.1}")),
                ratio,
                r.spread
                    .map_or("—".into(), |s| format!("{:.1}%", s * 100.0)),
                rss,
            );
        }
    }
    if !ns.is_empty() {
        let _ = writeln!(
            out,
            "\n### Flick VM interpreter, ns per instruction (slope between the two scales of a pair)\n"
        );
        for (k, v) in ns {
            let _ = writeln!(out, "- {k}: {v:.1}");
        }
    }
    out
}
