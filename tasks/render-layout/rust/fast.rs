//! render-layout, fast: structure of arrays. A node's size and position are
//! `[u32; 2]` indexed by axis (0 = x/width, 1 = y/height), so rows and
//! columns share one code path with the main axis `axis[v]`; the children
//! are in CSR form (`start`, `kids`), already ordered by id.

use std::{env, fs};

const P: u64 = 1_000_003;

struct Rng(u64);

impl Rng {
    fn below(&mut self, k: u64) -> u32 {
        self.0 = self.0 * 48_271 % 2_147_483_647;
        (self.0 % k) as u32
    }
}

struct Tree {
    parent: Vec<u32>,
    axis: Vec<u8>,
    pad: Vec<u32>,
    gap: Vec<u32>,
    /// The leaf sizes `(w, h)`.
    leaf: Vec<[u32; 2]>,
    /// The children of `v` are `kids[start[v]..start[v + 1]]`.
    start: Vec<u32>,
    kids: Vec<u32>,
    size: Vec<[u32; 2]>,
}

impl Tree {
    fn measure(&mut self, v: usize) {
        let (s, e) = (self.start[v] as usize, self.start[v + 1] as usize);
        if s == e {
            self.size[v] = self.leaf[v];
            return;
        }
        let a = self.axis[v] as usize;
        let (mut main, mut cross) = (0, 0);
        for &c in &self.kids[s..e] {
            let sc = self.size[c as usize];
            main += sc[a];
            cross = cross.max(sc[1 - a]);
        }
        let pad2 = 2 * self.pad[v];
        let mut out = [0; 2];
        out[a] = pad2 + main + self.gap[v] * (e - s - 1) as u32;
        out[1 - a] = pad2 + cross;
        self.size[v] = out;
    }
}

fn main() {
    let path = env::args().nth(1).expect("usage: render-layout <input>");
    let text = fs::read_to_string(path).expect("read input");
    let nums: Vec<u64> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (seed, n, edits) = (nums[0], nums[1] as usize, nums[2]);
    let mut rng = Rng(seed);
    let mut t = Tree {
        parent: vec![0; n],
        axis: vec![0; n],
        pad: vec![0; n],
        gap: vec![0; n],
        leaf: vec![[0; 2]; n],
        start: vec![0; n + 1],
        kids: vec![0; n.saturating_sub(1)],
        size: vec![[0; 2]; n],
    };
    for i in 0..n {
        if i > 0 {
            t.parent[i] = rng.below(i as u64);
        }
        t.axis[i] = rng.below(2) as u8;
        t.leaf[i] = [1 + rng.below(100), 1 + rng.below(30)];
        t.pad[i] = rng.below(5);
        t.gap[i] = rng.below(4);
    }
    // CSR: count, prefix-sum, then fill in id order so children stay sorted.
    for i in 1..n {
        t.start[t.parent[i] as usize + 1] += 1;
    }
    for v in 0..n {
        t.start[v + 1] += t.start[v];
    }
    let mut fill = t.start.clone();
    for i in 1..n {
        let p = t.parent[i] as usize;
        t.kids[fill[p] as usize] = i as u32;
        fill[p] += 1;
    }
    // Parents have smaller ids than their children: decreasing ids is bottom-up.
    for v in (0..n).rev() {
        t.measure(v);
    }
    let mut s = 0u64;
    for _ in 0..edits {
        let v = rng.below(n as u64) as usize;
        if t.start[v] == t.start[v + 1] {
            t.leaf[v] = [1 + rng.below(100), 1 + rng.below(30)];
        } else {
            t.gap[v] = rng.below(4);
        }
        let mut u = v;
        loop {
            t.measure(u);
            if u == 0 {
                break;
            }
            u = t.parent[u] as usize;
        }
        let root = t.size[0];
        s = (s + u64::from(root[0]) * 31 + u64::from(root[1])) % P;
    }
    // Increasing ids is top-down.
    let mut pos = vec![[0u32; 2]; n];
    for v in 0..n {
        let a = t.axis[v] as usize;
        let (pad, gap) = (t.pad[v], t.gap[v]);
        let mut at = pos[v][a] + pad;
        let cross = pos[v][1 - a] + pad;
        for &c in &t.kids[t.start[v] as usize..t.start[v + 1] as usize] {
            let c = c as usize;
            pos[c][a] = at;
            pos[c][1 - a] = cross;
            at += t.size[c][a] + gap;
        }
    }
    let mut d = 0u64;
    for (p, sz) in pos.iter().zip(&t.size) {
        let term = u64::from(p[0]) * 31 + u64::from(p[1]) * 17 + u64::from(sz[0]) * 7;
        d = (d + term + u64::from(sz[1])) % P;
    }
    println!("{s} {d}");
}
