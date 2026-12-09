//! aoc2025-d11, fast: names packed to `0 .. 17576`, outputs in compressed
//! sparse rows, Kahn's queue and path counts in flat arrays.

use std::{env, fs};

const P: u32 = 1_000_003;
const CODES: usize = 26 * 26 * 26;

/// The code of the three-letter name at `b[i..i + 3]`.
fn code(b: &[u8], i: usize) -> usize {
    (usize::from(b[i] - b'a') * 26 + usize::from(b[i + 1] - b'a')) * 26
        + usize::from(b[i + 2] - b'a')
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2025-d11 <input>");
    let b = fs::read(path).expect("read input");
    // first pass: out-degrees and in-degrees; a line is `abc: def ghi\n`
    let mut start = vec![0u32; CODES + 1];
    let mut indeg = vec![0u32; CODES];
    let mut sources = Vec::new();
    let mut i = 0;
    while i < b.len() {
        let from = code(&b, i);
        sources.push(from as u32);
        i += 4;
        while b[i] == b' ' {
            let to = code(&b, i + 1);
            start[from + 1] += 1;
            indeg[to] += 1;
            i += 4;
        }
        i += 1;
    }
    for c in 0..CODES {
        start[c + 1] += start[c];
    }
    // second pass: targets, each line's in its own row
    let mut targets = vec![0u32; start[CODES] as usize];
    let mut fill = start.clone();
    let mut i = 0;
    while i < b.len() {
        let from = code(&b, i);
        i += 4;
        while b[i] == b' ' {
            targets[fill[from] as usize] = code(&b, i + 1) as u32;
            fill[from] += 1;
            i += 4;
        }
        i += 1;
    }
    // Kahn: every device with a line or as a target; `out` has no line but is a target
    let mut order = Vec::with_capacity(sources.len() + 1);
    order.extend(sources.iter().copied().filter(|&s| indeg[s as usize] == 0));
    let mut head = 0;
    while head < order.len() {
        let u = order[head] as usize;
        head += 1;
        for &v in &targets[start[u] as usize..start[u + 1] as usize] {
            indeg[v as usize] -= 1;
            if indeg[v as usize] == 0 {
                order.push(v);
            }
        }
    }
    let name = |s: &[u8; 3]| code(s, 0);
    let (you, svr, out) = (name(b"you"), name(b"svr"), name(b"out"));
    let (dac, fft) = (name(b"dac"), name(b"fft"));
    let mut paths = vec![0u32; CODES];
    let mut states = vec![0u32; CODES * 4];
    paths[you] = 1;
    states[svr * 4] = 1;
    for &u in &order {
        let u = u as usize;
        let here = paths[u];
        let from: [u32; 4] = states[u * 4..u * 4 + 4].try_into().expect("four counts");
        for &v in &targets[start[u] as usize..start[u + 1] as usize] {
            let v = v as usize;
            paths[v] = (paths[v] + here) % P;
            let bit = usize::from(v == dac) | usize::from(v == fft) << 1;
            for (seen, &count) in from.iter().enumerate() {
                let slot = &mut states[v * 4 + (seen | bit)];
                *slot = (*slot + count) % P;
            }
        }
    }
    println!("{} {}", paths[out], states[out * 4 + 3]);
}
