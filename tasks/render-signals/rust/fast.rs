//! render-signals, fast: forward and reverse edges in flat CSR arrays, a
//! min-heap of ids, and per-batch stamps for "written" and "queued" instead
//! of clearing.

use std::cmp::Reverse;
use std::collections::BinaryHeap;
use std::{env, fs};

const P: u32 = 1_000_003;

struct Rng(u64);

impl Rng {
    fn below(&mut self, k: usize) -> u32 {
        self.0 = self.0 * 48_271 % 2_147_483_647;
        (self.0 % k as u64) as u32
    }
}

/// Derived signal `j` (id `S + j`): dependencies `dep[start[j]..start[j + 1]]`.
struct Graph {
    start: Vec<u32>,
    dep: Vec<u32>,
    op: Vec<u8>,
}

impl Graph {
    fn eval(&self, j: usize, values: &[u32]) -> u32 {
        let ds = &self.dep[self.start[j] as usize..self.start[j + 1] as usize];
        match self.op[j] {
            0 => ds.iter().map(|&d| values[d as usize]).sum::<u32>() % 1000,
            1 => ds.iter().map(|&d| values[d as usize]).max().unwrap_or(0),
            _ => (3 * values[ds[0] as usize] + values[ds[ds.len() - 1] as usize]) % 1000,
        }
    }
}

fn main() {
    let path = env::args().nth(1).expect("usage: render-signals <input>");
    let text = fs::read_to_string(path).expect("read input");
    let nums: Vec<usize> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (seed, n, batches, batch) = (nums[0], nums[1], nums[2], nums[3]);
    let sources = n / 8;
    let mut rng = Rng(seed as u64);
    let mut values = vec![0u32; n];
    for v in &mut values[..sources] {
        *v = rng.below(1000);
    }
    let mut g = Graph {
        start: Vec::with_capacity(n - sources + 1),
        dep: Vec::with_capacity(2 * (n - sources)),
        op: Vec::with_capacity(n - sources),
    };
    g.start.push(0);
    let mut rev_start = vec![0u32; n + 1];
    for i in sources..n {
        let k = 1 + rng.below(3);
        for _ in 0..k {
            let d = rng.below(i);
            g.dep.push(d);
            rev_start[d as usize + 1] += 1;
        }
        g.start.push(g.dep.len() as u32);
        g.op.push(rng.below(3) as u8);
    }
    for i in sources..n {
        values[i] = g.eval(i - sources, &values);
    }
    for i in 0..n {
        rev_start[i + 1] += rev_start[i];
    }
    // Dependents of `i`: `rev[rev_start[i]..rev_start[i + 1]]`.
    let mut fill = rev_start.clone();
    let mut rev = vec![0u32; g.dep.len()];
    for j in 0..n - sources {
        for &d in &g.dep[g.start[j] as usize..g.start[j + 1] as usize] {
            rev[fill[d as usize] as usize] = (sources + j) as u32;
            fill[d as usize] += 1;
        }
    }

    let mut written = vec![u32::MAX; sources];
    let mut before = vec![0u32; sources];
    let mut touched = Vec::with_capacity(batch);
    let mut queued = vec![u32::MAX; n];
    let mut heap = BinaryHeap::with_capacity(n);
    let (mut r, mut h) = (0u32, 0u32);
    for b in 0..batches as u32 {
        touched.clear();
        for _ in 0..batch {
            let s = rng.below(sources) as usize;
            if written[s] != b {
                written[s] = b;
                before[s] = values[s];
                touched.push(s);
            }
            values[s] = rng.below(1000);
        }
        let mut push = |i: usize, heap: &mut BinaryHeap<Reverse<u32>>| {
            for &d in &rev[rev_start[i] as usize..rev_start[i + 1] as usize] {
                if queued[d as usize] != b {
                    queued[d as usize] = b;
                    heap.push(Reverse(d));
                }
            }
        };
        for &s in &touched {
            if values[s] != before[s] {
                h = (h + (s as u32 + 1) * (values[s] + 1)) % P;
                push(s, &mut heap);
            }
        }
        while let Some(Reverse(i)) = heap.pop() {
            let i = i as usize;
            r += 1;
            let v = g.eval(i - sources, &values);
            if v != values[i] {
                values[i] = v;
                h = (h + (i as u32 + 1) * (v + 1)) % P;
                push(i, &mut heap);
            }
        }
    }
    let f = values
        .iter()
        .enumerate()
        .fold(0, |f, (i, &v)| (f + (i as u32 + 1) * v) % P);
    println!("{r} {h} {f}");
}
