//! aoc2025-d08, idiomatic: pairs as (distance, i, j) tuples sorted by the
//! library sort, then a union-find with path compression and union by size.

use std::{env, fs};

struct Circuits {
    parent: Vec<usize>,
    size: Vec<usize>,
    count: usize,
}

impl Circuits {
    fn new(n: usize) -> Self {
        Circuits {
            parent: (0..n).collect(),
            size: vec![1; n],
            count: n,
        }
    }

    fn find(&mut self, i: usize) -> usize {
        let root = self.parent[i];
        if root == i {
            return i;
        }
        let root = self.find(root);
        self.parent[i] = root;
        root
    }

    /// Joins the circuits of `a` and `b`; whether they were different.
    fn union(&mut self, a: usize, b: usize) -> bool {
        let (mut a, mut b) = (self.find(a), self.find(b));
        if a == b {
            return false;
        }
        if self.size[a] < self.size[b] {
            std::mem::swap(&mut a, &mut b);
        }
        self.parent[b] = a;
        self.size[a] += self.size[b];
        self.count -= 1;
        true
    }

    /// The product of the sizes of the three largest circuits.
    fn top3(&self) -> usize {
        let mut sizes: Vec<usize> = (0..self.parent.len())
            .filter(|&i| self.parent[i] == i)
            .map(|i| self.size[i])
            .collect();
        sizes.sort_unstable_by(|a, b| b.cmp(a));
        sizes.iter().take(3).product()
    }
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2025-d08 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let boxes: Vec<[i64; 3]> = text
        .lines()
        .map(|line| {
            let mut c = line
                .split(',')
                .map(|v| v.parse::<i64>().expect("a coordinate"));
            [(); 3].map(|_| c.next().expect("three coordinates"))
        })
        .collect();
    let n = boxes.len();
    let mut pairs = Vec::with_capacity(n * (n - 1) / 2);
    for (i, a) in boxes.iter().enumerate() {
        for (j, b) in boxes.iter().enumerate().skip(i + 1) {
            let d: i64 = a.iter().zip(b).map(|(p, q)| (p - q) * (p - q)).sum();
            pairs.push((d, i, j));
        }
    }
    pairs.sort();
    let mut circuits = Circuits::new(n);
    let (mut part1, mut part2) = (0, 0);
    for (k, &(_, i, j)) in pairs.iter().enumerate() {
        if k == n {
            part1 = circuits.top3();
        }
        if circuits.union(i, j) && circuits.count == 1 {
            part2 = boxes[i][0] * boxes[j][0];
            break;
        }
    }
    assert!(part1 > 0, "three circuits are left after the first N pairs");
    println!("{part1} {part2}");
}
