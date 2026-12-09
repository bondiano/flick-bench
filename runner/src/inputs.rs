//! Input generators named by `generator` in `task.toml`.

mod geometry;
mod graphs;
mod lab;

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
        "disk-map" => disk_map(int("seed")?, int("len")? as usize),
        "region-grid" => region_grid(int("seed")?, int("size")? as usize),
        "maze" => maze(int("seed")?, int("size")? as usize),
        "secrets" => secrets(int("seed")?, int("count")? as usize),
        "track" => graphs::track(int("seed")?, int("size")? as usize),
        "lan" => graphs::lan(
            int("seed")?,
            int("nodes")? as usize,
            int("degree")? as usize,
            int("clique")? as usize,
        ),
        "rolls" => lab::rolls(int("seed")?, int("size")? as usize, int("percent")?),
        "intervals" => lab::intervals(int("seed")?, int("ranges")? as usize, int("ids")? as usize),
        "splitters" => lab::splitters(
            int("seed")?,
            int("width")? as usize,
            int("height")? as usize,
        ),
        "points3d" => geometry::points3d(int("seed")?, int("count")? as usize, int("max")?),
        "orthogon" => geometry::orthogon(int("seed")?, int("steps")? as usize, int("radius")?),
        "dag" => graphs::dag(
            int("seed")?,
            int("layers")? as usize,
            int("width")? as usize,
            int("degree")? as usize,
        ),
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
    rows(&cells, n)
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

/// One line of `len` digits: even positions (files) `1..=9`, odd positions
/// (free space) `0..=9`.
fn disk_map(seed: u64, len: usize) -> String {
    let mut rng = Minstd::new(seed);
    let mut text: String = (0..len)
        .map(|i| {
            let d = if i % 2 == 0 {
                1 + rng.below(9)
            } else {
                rng.below(10)
            };
            char::from(b'0' + d as u8)
        })
        .collect();
    text.push('\n');
    text
}

/// A square grid of uppercase letters in irregular regions: `size * size / 32`
/// random seed cells with random letters grow by randomized flood fill (a
/// random frontier cell claims its neighbours), so equal letters may touch and
/// merge and some regions enclose others.
fn region_grid(seed: u64, size: usize) -> String {
    let mut rng = Minstd::new(seed);
    let n = size;
    let mut cells = vec![0u8; n * n];
    let mut frontier: Vec<(usize, u8)> = (0..(n * n / 32).max(1))
        .map(|_| {
            (
                rng.below((n * n) as u64) as usize,
                b'A' + rng.below(26) as u8,
            )
        })
        .collect();
    while !frontier.is_empty() {
        let (i, letter) = frontier.swap_remove(rng.below(frontier.len() as u64) as usize);
        if cells[i] != 0 {
            continue;
        }
        cells[i] = letter;
        let (x, y) = (i % n, i / n);
        if x > 0 {
            frontier.push((i - 1, letter));
        }
        if x + 1 < n {
            frontier.push((i + 1, letter));
        }
        if y > 0 {
            frontier.push((i - n, letter));
        }
        if y + 1 < n {
            frontier.push((i + n, letter));
        }
    }
    rows(&cells, n)
}

/// A square maze of odd `size`: walls `#` around the border, corridors `.`,
/// `S` in the bottom-left corner cell and `E` in the top-right one. A
/// randomized depth-first search carves a perfect maze on the odd cells, then
/// `size * size / 40` random interior walls between two corridors are removed,
/// so several shortest paths may exist.
fn maze(seed: u64, size: usize) -> String {
    let mut rng = Minstd::new(seed);
    let n = size | 1;
    let mut cells = carve(&mut rng, n);
    for _ in 0..n * n / 40 {
        let (x, y) = (
            1 + rng.below((n - 2) as u64) as usize,
            1 + rng.below((n - 2) as u64) as usize,
        );
        let i = y * n + x;
        let open = |j: usize| cells[j] == b'.';
        if cells[i] == b'#' && ((open(i - 1) && open(i + 1)) || (open(i - n) && open(i + n))) {
            cells[i] = b'.';
        }
    }
    cells[(n - 2) * n + 1] = b'S';
    cells[n + n - 2] = b'E';
    rows(&cells, n)
}

/// A perfect maze on the odd cells of an `n * n` grid (odd `n`, walls `#`,
/// corridors `.`), carved by a randomized depth-first search from the
/// bottom-left corner cell.
fn carve(rng: &mut Minstd, n: usize) -> Vec<u8> {
    let mut cells = vec![b'#'; n * n];
    let start = (n - 2) * n + 1;
    cells[start] = b'.';
    let mut stack = vec![start];
    while let Some(&c) = stack.last() {
        let (x, y) = (c % n, c / n);
        let mut next = Vec::with_capacity(4);
        if x >= 3 && cells[c - 2] == b'#' {
            next.push(c - 2);
        }
        if x + 3 < n && cells[c + 2] == b'#' {
            next.push(c + 2);
        }
        if y >= 3 && cells[c - 2 * n] == b'#' {
            next.push(c - 2 * n);
        }
        if y + 3 < n && cells[c + 2 * n] == b'#' {
            next.push(c + 2 * n);
        }
        if next.is_empty() {
            stack.pop();
            continue;
        }
        let d = next[rng.below(next.len() as u64) as usize];
        cells[(c + d) / 2] = b'.';
        cells[d] = b'.';
        stack.push(d);
    }
    cells
}

/// `count` lines, each an initial secret in `1..2^24`.
fn secrets(seed: u64, count: usize) -> String {
    let mut rng = Minstd::new(seed);
    (0..count)
        .map(|_| format!("{}\n", 1 + rng.below((1 << 24) - 1)))
        .collect()
}

pub(crate) fn rows(cells: &[u8], n: usize) -> String {
    let mut text = String::with_capacity(n * (n + 1));
    for row in cells.chunks(n) {
        text.push_str(std::str::from_utf8(row).expect("ascii grid"));
        text.push('\n');
    }
    text
}

#[cfg(test)]
mod tests {
    use super::{disk_map, maze, region_grid, secrets};

    #[test]
    fn shapes() {
        let d = disk_map(1, 101);
        assert_eq!(d.trim_end().len(), 101);
        assert!(d.trim_end().chars().step_by(2).all(|c| c != '0'));
        let g = region_grid(1, 50);
        assert_eq!(g.lines().count(), 50);
        assert!(
            g.lines()
                .all(|l| l.len() == 50 && l.bytes().all(|b| b.is_ascii_uppercase()))
        );
        assert_eq!(secrets(1, 7).lines().count(), 7);
    }

    #[test]
    fn maze_connects_start_to_end() {
        let n = 41;
        let m: Vec<u8> = maze(3, n).bytes().filter(|&b| b != b'\n').collect();
        let (s, e) = (
            m.iter().position(|&b| b == b'S').unwrap(),
            m.iter().position(|&b| b == b'E').unwrap(),
        );
        let mut seen = vec![false; n * n];
        let mut todo = vec![s];
        seen[s] = true;
        while let Some(c) = todo.pop() {
            for d in [c - 1, c + 1, c - n, c + n] {
                if m[d] != b'#' && !seen[d] {
                    seen[d] = true;
                    todo.push(d);
                }
            }
        }
        assert!(seen[e]);
        assert!(m[..n].iter().all(|&b| b == b'#'));
    }
}
