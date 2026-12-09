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
    fn lan_has_the_planted_clique() {
        let text = lan(2, 100, 6, 7);
        assert_eq!(text.lines().count(), 300);
        assert!(text.lines().all(|l| l.len() == 5 && &l[2..3] == "-"));
        let names: std::collections::BTreeSet<&str> =
            text.lines().flat_map(|l| [&l[..2], &l[3..]]).collect();
        assert_eq!(names.len(), 100);
    }
}
