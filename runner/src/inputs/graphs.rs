//! Generators for graph-shaped puzzles: a race track and a computer network.

use std::collections::{BTreeSet, VecDeque};

use super::{carve, rows};
use crate::prng::Minstd;

/// A race track of odd `size`: a perfect maze whose cells off the unique path
/// from `S` (bottom-left inner corner) to `E` (top-right inner corner) are
/// walls again, so the floor is one path without branches.
pub fn track(seed: u64, size: usize) -> String {
    let mut rng = Minstd::new(seed);
    let n = size | 1;
    let mut cells = carve(&mut rng, n);
    let (start, end) = ((n - 2) * n + 1, n + n - 2);
    let mut parent = vec![usize::MAX; n * n];
    parent[start] = start;
    let mut queue = VecDeque::from([start]);
    while let Some(c) = queue.pop_front() {
        for d in [c - 1, c + 1, c - n, c + n] {
            if cells[d] == b'.' && parent[d] == usize::MAX {
                parent[d] = c;
                queue.push_back(d);
            }
        }
    }
    let mut on_path = vec![false; n * n];
    let mut c = end;
    while c != start {
        on_path[c] = true;
        c = parent[c];
    }
    on_path[start] = true;
    for (cell, &keep) in cells.iter_mut().zip(&on_path) {
        if !keep {
            *cell = b'#';
        }
    }
    cells[start] = b'S';
    cells[end] = b'E';
    rows(&cells, n)
}

/// An undirected network of `nodes` (at most 676) computers with distinct
/// two-letter names: a planted clique of `clique` computers, then random links
/// until there are `nodes * degree / 2` of them. One line `ab-cd` per link, in
/// random order and orientation.
pub fn lan(seed: u64, nodes: usize, degree: usize, clique: usize) -> String {
    assert!(nodes <= 676 && clique <= nodes, "lan: at most 676 nodes");
    let mut rng = Minstd::new(seed);
    let mut names: Vec<usize> = (0..676).collect();
    shuffle(&mut rng, &mut names);
    let mut links = BTreeSet::new();
    for a in 0..clique {
        for b in a + 1..clique {
            links.insert((a, b));
        }
    }
    while links.len() < nodes * degree / 2 {
        let (a, b) = (
            rng.below(nodes as u64) as usize,
            rng.below(nodes as u64) as usize,
        );
        if a != b {
            links.insert((a.min(b), a.max(b)));
        }
    }
    let mut links: Vec<_> = links.into_iter().collect();
    shuffle(&mut rng, &mut links);
    let name = |i: usize| {
        let letter = |k: usize| char::from(b'a' + u8::try_from(k).expect("a letter index"));
        [letter(names[i] / 26), letter(names[i] % 26)]
    };
    let mut text = String::with_capacity(links.len() * 6);
    for (a, b) in links {
        let (a, b) = if rng.below(2) == 0 { (a, b) } else { (b, a) };
        text.extend(name(a));
        text.push('-');
        text.extend(name(b));
        text.push('\n');
    }
    text
}

/// A layered directed acyclic graph of devices with three-letter names, one
/// line `name: a b c` per device with outputs, in random order. `svr` is the
/// only device of layer 0; `you`, `fft` and `dac` sit in layers `L/4`, `L/3`
/// and `2L/3` of `layers`; each device links to `degree` distinct devices of
/// the next two layers (at least one in the next), and the last layer links to
/// `out`. Layers 1.. hold `width` devices each.
pub fn dag(seed: u64, layers: usize, width: usize, degree: usize) -> String {
    let mut rng = Minstd::new(seed);
    let mut pool: Vec<usize> = (0..26 * 26 * 26).collect();
    shuffle(&mut rng, &mut pool);
    let fixed = ["svr", "you", "fft", "dac", "out"].map(id);
    pool.retain(|n| !fixed.contains(n));
    let mut names = pool.into_iter();
    let mut layer: Vec<Vec<usize>> = (0..layers)
        .map(|l| {
            let w = if l == 0 { 1 } else { width };
            (0..w)
                .map(|_| names.next().expect("enough names"))
                .collect()
        })
        .collect();
    layer[0][0] = fixed[0];
    for (name, at) in [
        (fixed[1], layers / 4),
        (fixed[2], layers / 3),
        (fixed[3], 2 * layers / 3),
    ] {
        let row = &mut layer[at.max(1)];
        let mut slot = rng.below(width as u64) as usize;
        // with few layers two fixed devices may share a layer: never overwrite one
        while fixed.contains(&row[slot]) {
            slot = rng.below(width as u64) as usize;
        }
        row[slot] = name;
    }
    let mut lines = Vec::new();
    for l in 0..layers {
        for &from in &layer[l] {
            let outs: Vec<usize> = if l + 1 == layers {
                vec![fixed[4]]
            } else {
                let mut outs = BTreeSet::from([layer[l + 1][rng.below(width as u64) as usize]]);
                let reach: Vec<usize> = layer[l + 1..(l + 3).min(layers)].concat();
                while outs.len() < degree.min(reach.len()) {
                    outs.insert(reach[rng.below(reach.len() as u64) as usize]);
                }
                let mut outs: Vec<usize> = outs.into_iter().collect();
                shuffle(&mut rng, &mut outs);
                outs
            };
            let outs: Vec<String> = outs.into_iter().map(name).collect();
            lines.push(format!("{}: {}\n", name(from), outs.join(" ")));
        }
    }
    shuffle(&mut rng, &mut lines);
    lines.concat()
}

fn id(name: &str) -> usize {
    name.bytes().fold(0, |n, b| n * 26 + usize::from(b - b'a'))
}

fn name(id: usize) -> String {
    let letter = |k: usize| char::from(b'a' + u8::try_from(k % 26).expect("a letter"));
    [letter(id / 676), letter(id / 26), letter(id)]
        .iter()
        .collect()
}

fn shuffle<T>(rng: &mut Minstd, xs: &mut [T]) {
    for i in (1..xs.len()).rev() {
        xs.swap(i, rng.below(i as u64 + 1) as usize);
    }
}

#[cfg(test)]
mod tests {
    use super::{lan, track};

    #[test]
    fn track_is_one_path() {
        let n = 41;
        let t: Vec<u8> = track(5, n).bytes().filter(|&b| b != b'\n').collect();
        let floor = |i: usize| t[i] != b'#';
        let degree = |i: usize| {
            [i - 1, i + 1, i - n, i + n]
                .into_iter()
                .filter(|&j| floor(j))
                .count()
        };
        let ends = (0..n * n).filter(|&i| floor(i) && degree(i) == 1).count();
        assert_eq!(ends, 2);
        assert!((0..n * n).all(|i| !floor(i) || degree(i) <= 2));
        assert_eq!(t[(n - 2) * n + 1], b'S');
        assert_eq!(t[n + n - 2], b'E');
    }

    #[test]
    fn dag_names_the_fixed_devices() {
        let text = super::dag(3, 12, 20, 3);
        for n in ["svr:", "you:", "fft:", "dac:", " out"] {
            assert!(text.contains(n), "{n}");
        }
        assert!(!text.contains("out:"));
        assert_eq!(text.lines().count(), 1 + 11 * 20);
        let few = super::dag(1, 3, 2, 1);
        for n in ["svr:", "you:", "fft:", "dac:"] {
            assert!(few.contains(n), "{n} with 3 layers");
        }
    }

    #[test]
    fn lan_has_the_planted_clique() {
        let text = lan(2, 100, 6, 7);
        assert_eq!(text.lines().count(), 300);
        assert!(text.lines().all(|l| l.len() == 5 && &l[2..3] == "-"));
        let names: std::collections::BTreeSet<&str> =
            text.lines().flat_map(|l| [&l[..2], &l[3..]]).collect();
        assert_eq!(names.len(), 100);
    }
}
