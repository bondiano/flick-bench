//! dist-crdt, fast: a replica keeps one sorted array per element whose
//! entries are `tag * 2 + removed`, so a merge is one linear merge per
//! element (into a reused scratch buffer) and a remove sets the flag bits.

use std::{env, fs, mem};

const P: u64 = 1_000_003;

struct Replica {
    counter: Vec<u32>,
    sets: Vec<Vec<u32>>,
    seq: u32,
}

/// `dst` becomes the union of `dst` and `src`; equal tags OR their flags.
fn merge_set(dst: &mut Vec<u32>, src: &[u32], scratch: &mut Vec<u32>) {
    if src.is_empty() {
        return;
    }
    if dst.is_empty() {
        dst.extend_from_slice(src);
        return;
    }
    scratch.clear();
    let (mut i, mut j) = (0, 0);
    while i < dst.len() && j < src.len() {
        let (a, b) = (dst[i], src[j]);
        if a >> 1 < b >> 1 {
            scratch.push(a);
            i += 1;
        } else if b >> 1 < a >> 1 {
            scratch.push(b);
            j += 1;
        } else {
            scratch.push(a | b);
            i += 1;
            j += 1;
        }
    }
    scratch.extend_from_slice(&dst[i..]);
    scratch.extend_from_slice(&src[j..]);
    mem::swap(dst, scratch);
}

fn merge(dst: &mut Replica, src: &Replica, scratch: &mut Vec<u32>) {
    for (c, &o) in dst.counter.iter_mut().zip(&src.counter) {
        *c = (*c).max(o);
    }
    for (d, s) in dst.sets.iter_mut().zip(&src.sets) {
        merge_set(d, s, scratch);
    }
}

fn main() {
    let path = env::args().nth(1).expect("usage: dist-crdt <input>");
    let text = fs::read_to_string(path).expect("read input");
    let nums: Vec<u64> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (n, ops, elements) = (nums[1] as usize, nums[2], nums[3] as usize);
    let mut state = nums[0];
    let mut below = |k: usize| {
        state = state * 48_271 % 2_147_483_647;
        (state % k as u64) as usize
    };
    let mut replicas: Vec<Replica> = (0..n)
        .map(|_| Replica {
            counter: vec![0; n],
            sets: vec![Vec::new(); elements],
            seq: 0,
        })
        .collect();
    let mut scratch = Vec::new();
    for _ in 0..ops {
        let r = below(n);
        match below(10) {
            0..=3 => replicas[r].counter[r] += 1 + below(5) as u32,
            4..=6 => {
                let e = below(elements);
                let rep = &mut replicas[r];
                rep.seq += 1;
                let entry = ((r as u32) << 20 | rep.seq) << 1;
                let set = &mut rep.sets[e];
                let at = set.partition_point(|&x| x < entry);
                set.insert(at, entry);
            }
            7 | 8 => {
                let e = below(elements);
                for x in &mut replicas[r].sets[e] {
                    *x |= 1;
                }
            }
            _ => {
                let q = below(n);
                if q != r {
                    let [a, b] = replicas.get_disjoint_mut([r, q]).expect("distinct");
                    merge(a, b, &mut scratch);
                }
            }
        }
    }
    let (first, rest) = replicas.split_first_mut().expect("a replica");
    for q in rest.iter() {
        merge(first, q, &mut scratch);
    }
    let v = first.counter.iter().map(|&c| u64::from(c)).sum::<u64>() % P;
    let (mut c, mut d) = (0, 0);
    for (e, set) in first.sets.iter().enumerate() {
        let live = set.iter().filter(|&&x| x & 1 == 0).count() as u64;
        if live > 0 {
            c += 1;
            d = (d + (e as u64 + 1) * live) % P;
        }
    }
    println!("{v} {c} {d}");
}
