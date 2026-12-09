//! Languages: where implementations live, how to detect, build and run them.

use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

use crate::task::Task;

pub const LANGS: [&str; 9] = [
    "rust", "flick", "go", "js", "java", "ocaml", "erlang", "python", "lua",
];
pub const LEVELS: [&str; 2] = ["idiomatic", "fast"];

/// One runnable program: a task's implementation in one language, level and
/// execution variant (Flick has five, OCaml two).
#[derive(Debug, Clone)]
pub struct Impl {
    pub task: String,
    pub lang: &'static str,
    pub level: &'static str,
    pub variant: &'static str,
    pub source: PathBuf,
}

impl Impl {
    pub fn key(&self) -> String {
        format!("{}/{}/{}", self.lang, self.level, self.variant)
    }

    fn build_dir(&self, root: &Path) -> PathBuf {
        root.join("build")
            .join(self.lang)
            .join(format!("{}-{}", self.task, self.level))
    }
}

pub fn variants(lang: &str) -> &'static [&'static str] {
    match lang {
        "flick" => &["vm-reference", "vm-interp", "vm-native", "js", "go"],
        "ocaml" => &["native", "bytecode"],
        _ => &["default"],
    }
}

/// Whether `imp` is a Flick VM variant that reports `--stats-json` counters.
pub fn has_vm_stats(imp: &Impl) -> bool {
    imp.lang == "flick" && imp.variant.starts_with("vm-")
}

fn source_of(task: &Task, lang: &str, level: &str) -> PathBuf {
    let dir = task.dir.join(lang);
    match lang {
        "rust" | "js" | "python" | "lua" | "ocaml" => {
            let ext = match lang {
                "rust" => "rs",
                "js" => "mjs",
                "python" => "py",
                "lua" => "lua",
                _ => "ml",
            };
            dir.join(format!("{level}.{ext}"))
        }
        "go" => dir.join(level).join("main.go"),
        "java" => dir.join(level).join("Main.java"),
        "erlang" => dir.join(level).join("bench.erl"),
        "flick" => dir.join(level).join("flick.toml"),
        _ => dir.join(level),
    }
}

/// Every implementation present on disk for `task`, with its variants.
pub fn discover(task: &Task) -> Vec<Impl> {
    let mut found = Vec::new();
    for lang in LANGS {
        for level in LEVELS {
            let source = source_of(task, lang, level);
            if !source.exists() {
                continue;
            }
            for variant in variants(lang) {
                found.push(Impl {
                    task: task.id.clone(),
                    lang,
                    level,
                    variant,
                    source: source.clone(),
                });
            }
        }
    }
    found
}

fn first_line(cmd: &str, args: &[&str]) -> Option<String> {
    let out = Command::new(cmd).args(args).output().ok()?;
    if !out.status.success() {
        return None;
    }
    let text = format!(
        "{}{}",
        String::from_utf8_lossy(&out.stdout),
        String::from_utf8_lossy(&out.stderr)
    );
    text.lines()
        .map(str::trim)
        .find(|l| !l.is_empty())
        .map(str::to_owned)
}

/// The tools in effect for this run.
#[derive(Debug, Default, serde::Serialize)]
pub struct Toolchains {
    pub versions: BTreeMap<String, String>,
    #[serde(skip)]
    pub lua: Option<String>,
    #[serde(skip)]
    pub python: Option<String>,
    #[serde(skip)]
    pub flick: Option<PathBuf>,
    #[serde(skip)]
    pub flick_vm: Option<PathBuf>,
    /// The VM takes `--vm-tier reference|engine --native on|off` (Flick after
    /// the tier rename) instead of `--vm-tier 0|1|2`.
    #[serde(skip)]
    pub vm_named_tiers: bool,
}

impl Toolchains {
    pub fn detect() -> Self {
        let mut t = Toolchains::default();
        let mut put = |name: &str, v: Option<String>| {
            if let Some(v) = v {
                t.versions.insert(name.to_owned(), v);
            }
        };
        put("rust", first_line("rustc", &["--version"]));
        put("go", first_line("go", &["version"]));
        put("js", first_line("node", &["--version"]));
        put(
            "java",
            first_line("java", &["-version"])
                .filter(|_| first_line("javac", &["-version"]).is_some()),
        );
        put("ocaml", first_line("ocamlopt", &["-version"]));
        let otp = "io:format(\"OTP ~s~n\", [erlang:system_info(otp_release)]), halt().";
        put("erlang", first_line("erl", &["-noshell", "-eval", otp]));
        let python = ["python3", "python"]
            .into_iter()
            .find(|p| first_line(p, &["--version"]).is_some_and(|v| v.contains("Python 3")));
        put("python", python.and_then(|p| first_line(p, &["--version"])));
        let lua = ["lua5.4", "lua"]
            .into_iter()
            .find(|l| first_line(l, &["-v"]).is_some_and(|v| v.contains("5.4")));
        put("lua", lua.and_then(|l| first_line(l, &["-v"])));
        let flick = std::env::var_os("FLICK")
            .map(PathBuf::from)
            .unwrap_or_else(|| "flick".into());
        let flick_vm = std::env::var_os("FLICK_VM")
            .map(PathBuf::from)
            .unwrap_or_else(|| "flick-vm".into());
        let fv = first_line(flick.to_str().unwrap_or("flick"), &["--version"]);
        let vv = first_line(flick_vm.to_str().unwrap_or("flick-vm"), &["--version"]);
        if let (Some(fv), Some(vv)) = (fv, vv) {
            let label = std::env::var("FLICK_LABEL").unwrap_or_else(|_| "local".into());
            t.versions
                .insert("flick".into(), format!("{fv} / {vv} ({label})"));
            t.vm_named_tiers = Command::new(&flick_vm)
                .args(["run", "--help"])
                .output()
                .is_ok_and(|o| {
                    String::from_utf8_lossy(&o.stdout).contains("--native")
                        || String::from_utf8_lossy(&o.stderr).contains("--native")
                });
            t.flick = Some(flick);
            t.flick_vm = Some(flick_vm);
        }
        t.lua = lua.map(str::to_owned);
        t.python = python.map(str::to_owned);
        t
    }

    pub fn has(&self, lang: &str) -> bool {
        self.versions.contains_key(lang)
    }
}

fn exe(path: PathBuf) -> PathBuf {
    if cfg!(windows) {
        path.with_extension("exe")
    } else {
        path
    }
}

fn status(cmd: &mut Command) -> Result<(), String> {
    let out = cmd.output().map_err(|e| format!("{cmd:?}: {e}"))?;
    if out.status.success() {
        Ok(())
    } else {
        Err(format!(
            "{cmd:?} failed:\n{}{}",
            String::from_utf8_lossy(&out.stdout),
            String::from_utf8_lossy(&out.stderr)
        ))
    }
}

/// Builds an implementation once per (task, lang, level); variants share it.
/// Rust is built for the whole workspace by the caller.
pub fn build(imp: &Impl, root: &Path, tools: &Toolchains) -> Result<(), String> {
    let out = imp.build_dir(root);
    fs::create_dir_all(&out).map_err(|e| e.to_string())?;
    match imp.lang {
        "go" => status(
            Command::new("go")
                .current_dir(root)
                .args(["build", "-trimpath", "-o"])
                .arg(exe(out.join("main")))
                .arg(format!(
                    "./{}",
                    rel(root, imp.source.parent().unwrap_or(root))
                )),
        ),
        "java" => status(Command::new("javac").arg("-d").arg(&out).arg(&imp.source)),
        "ocaml" => {
            fs::copy(&imp.source, out.join("main.ml")).map_err(|e| e.to_string())?;
            status(
                Command::new("ocamlopt")
                    .current_dir(&out)
                    .arg("-o")
                    .arg(exe(out.join("main")))
                    .arg("main.ml"),
            )?;
            status(
                Command::new("ocamlc")
                    .current_dir(&out)
                    .args(["-o", "main.byte", "main.ml"]),
            )
        }
        "erlang" => status(Command::new("erlc").arg("-o").arg(&out).arg(&imp.source)),
        "flick" => {
            let flick = tools.flick.as_ref().ok_or("flick not found")?;
            let project = imp.source.parent().unwrap_or(root);
            status(Command::new(flick).current_dir(project).arg("install"))?;
            for target in ["vm", "js", "go"] {
                status(
                    Command::new(flick)
                        .current_dir(project)
                        .args([
                            "build",
                            "--profile",
                            "release",
                            "--quiet",
                            "--target",
                            target,
                            "--out-dir",
                        ])
                        .arg(out.join(target)),
                )?;
            }
            Ok(())
        }
        _ => Ok(()),
    }
}

fn rel(root: &Path, path: &Path) -> String {
    path.strip_prefix(root)
        .unwrap_or(path)
        .to_string_lossy()
        .replace('\\', "/")
}

fn find_fvm(dir: &Path) -> PathBuf {
    fs::read_dir(dir)
        .ok()
        .and_then(|it| {
            it.flatten()
                .map(|e| e.path())
                .find(|p| p.extension().is_some_and(|x| x == "fvm"))
        })
        .unwrap_or_else(|| dir.join("main.fvm"))
}

/// The command that runs `imp` on `input` with `threads` workers.
pub fn command(
    imp: &Impl,
    root: &Path,
    tools: &Toolchains,
    input: &Path,
    threads: Option<u32>,
    stats: bool,
) -> Command {
    let out = imp.build_dir(root);
    let t = threads.unwrap_or(1).to_string();
    let mut cmd = match (imp.lang, imp.variant) {
        ("rust", _) => Command::new(exe(root
            .join("target/release")
            .join(format!("{}-{}", imp.task, imp.level)))),
        ("go", _) => Command::new(exe(out.join("main"))),
        ("js", _) => {
            let mut c = Command::new("node");
            c.arg(&imp.source);
            c
        }
        ("java", _) => {
            let mut c = Command::new("java");
            c.args(["-Xss512m", "-Xmx2g"]);
            if threads.is_some() {
                c.arg(format!("-XX:ActiveProcessorCount={t}"));
            }
            c.arg("-cp").arg(&out).arg("Main");
            c
        }
        ("ocaml", "bytecode") => {
            let mut c = Command::new("ocamlrun");
            c.arg(out.join("main.byte"));
            c
        }
        ("ocaml", _) => Command::new(exe(out.join("main"))),
        ("erlang", _) => {
            let mut c = Command::new("erl");
            c.args([
                "-noshell",
                "+sbwt",
                "none",
                "+sbwtdcpu",
                "none",
                "+sbwtdio",
                "none",
            ]);
            if threads.is_some() {
                c.args(["+S", &format!("{t}:{t}")]);
            }
            c.arg("-pa").arg(&out).args(["-run", "bench", "main"]);
            c
        }
        ("python", _) => {
            let mut c = Command::new(tools.python.as_deref().unwrap_or("python3"));
            c.arg(&imp.source);
            c
        }
        ("lua", _) => {
            let mut c = Command::new(tools.lua.as_deref().unwrap_or("lua"));
            c.arg(&imp.source);
            c
        }
        ("flick", "js") => {
            let mut c = Command::new("node");
            c.arg(out.join("js/flick-main.js"));
            c
        }
        ("flick", "go") => Command::new(exe(out.join("go/flick-main"))),
        ("flick", vm) => {
            let tier: &[&str] = match (vm, tools.vm_named_tiers) {
                ("vm-reference", true) => &["reference"],
                ("vm-interp", true) => &["engine", "--native", "off"],
                (_, true) => &["engine", "--native", "on"],
                ("vm-reference", false) => &["0"],
                ("vm-interp", false) => &["1"],
                (_, false) => &["2"],
            };
            let mut c = Command::new(tools.flick_vm.clone().unwrap_or_else(|| "flick-vm".into()));
            c.args(["run", "--vm-tier"]).args(tier);
            if stats {
                c.args(["--stats-json", "-"]);
            }
            c.arg(find_fvm(&out.join("vm"))).arg("--");
            c
        }
        _ => Command::new("false"),
    };
    cmd.arg(input);
    if let Some(n) = threads {
        cmd.arg(n.to_string());
        if matches!(imp.lang, "go" | "flick") {
            cmd.env("GOMAXPROCS", n.to_string());
        }
    }
    cmd.current_dir(root);
    cmd
}
