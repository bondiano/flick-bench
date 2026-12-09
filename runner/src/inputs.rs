//! Input generators named by `generator` in `task.toml`.

use std::fs;
use std::path::Path;

use crate::prng::Minstd;
use crate::task::Task;

pub fn generate(task: &Task, scale: &str, out: &Path) -> Result<(), String> {
    let params = task
        .scales
        .get(scale)
        .ok_or_else(|| format!("{}: no scale `{scale}`", task.id))?;
    let int = |key: &str| -> Result<u64, String> {
        params
            .get(key)
            .and_then(toml::Value::as_integer)
            .and_then(|v| u64::try_from(v).ok())
            .ok_or_else(|| format!("{}: scale `{scale}` needs integer `{key}`", task.id))
    };
    let text = match task.generator.as_str() {
        "line" => {
            let line = params
                .get("line")
                .and_then(toml::Value::as_str)
                .ok_or_else(|| format!("{}: scale `{scale}` needs `line`", task.id))?;
            format!("{line}\n")
        }
        "guard-grid" => guard_grid(int("seed")?, int("size")? as usize),
        other => return Err(format!("{}: unknown generator `{other}`", task.id)),
    };
    if let Some(dir) = out.parent() {
        fs::create_dir_all(dir).map_err(|e| e.to_string())?;
    }
    // Write then rename, so a concurrent reader never sees a partial file.
    let tmp = out.with_extension(format!("tmp{}", std::process::id()));
    fs::write(&tmp, text).map_err(|e| format!("{}: {e}", tmp.display()))?;
    fs::rename(&tmp, out).map_err(|e| format!("{}: {e}", out.display()))
}

/// A square grid whose walk from `^` covers about 30% of the cells, like real
/// puzzle inputs. Starting from light noise, it repeatedly places an obstacle
/// on a cell of the walk's last eight straight runs that the walk visits only
/// once, keeping the change when the walk still leaves the grid and gets
/// longer.
fn guard_grid(seed: u64, size: usize) -> String {
    let mut rng = Minstd::new(seed);
    let n = size;
    let mut cells: Vec<u8> = (0..n * n)
        .map(|_| if rng.below(40) == 0 { b'#' } else { b'.' })
        .collect();
    let start = (n / 2) * n + n / 2;
    cells[start] = b'.';
    let mut best = loop {
        if let Some(w) = walk(&cells, n, start) {
            break w;
        }
        let i = rng.below((n * n) as u64) as usize;
        cells[i] = b'.';
    };
    let (target, mut fails) = (n * n * 3 / 10, 0);
    while best.0 < target && fails < 300 && !best.1.is_empty() {
        let j = best.1[rng.below(best.1.len() as u64) as usize];
        cells[j] = b'#';
        match walk(&cells, n, start) {
            Some(w) if w.0 > best.0 => {
                best = w;
                fails = 0;
            }
            _ => {
                cells[j] = b'.';
                fails += 1;
            }
        }
    }
    cells[start] = b'^';
    let mut text = String::with_capacity(n * (n + 1));
    for row in cells.chunks(n) {
        text.push_str(std::str::from_utf8(row).expect("ascii grid"));
        text.push('\n');
    }
    text
}

/// The number of distinct cells of the walk and the cells of its last eight
/// straight runs that it visits once, or `None` when the walk loops.
fn walk(cells: &[u8], n: usize, start: usize) -> Option<(usize, Vec<usize>)> {
    const DIRS: [(isize, isize); 4] = [(0, -1), (1, 0), (0, 1), (-1, 0)];
    let w = n as isize;
    let (mut x, mut y, mut d) = ((start % n) as isize, (start / n) as isize, 0usize);
    let mut seen = vec![0u8; n * n];
    let mut count = vec![0u8; n * n];
    let mut runs: Vec<Vec<usize>> = vec![Vec::new()];
    let mut unique = 0;
    loop {
        let i = (y * w + x) as usize;
        if seen[i] == 0 {
            unique += 1;
        }
        if seen[i] & (1 << d) != 0 {
            return None;
        }
        seen[i] |= 1 << d;
        count[i] = count[i].saturating_add(1);
        let (nx, ny) = (x + DIRS[d].0, y + DIRS[d].1);
        if nx < 0 || ny < 0 || nx >= w || ny >= w {
            let tail = runs[runs.len().saturating_sub(8)..].iter().flatten();
            return Some((unique, tail.copied().filter(|&c| count[c] == 1).collect()));
        }
        let j = (ny * w + nx) as usize;
        if cells[j] == b'#' {
            d = (d + 1) % 4;
            runs.push(Vec::new());
        } else {
            (x, y) = (nx, ny);
            runs.last_mut().expect("a run").push(j);
        }
    }
}
