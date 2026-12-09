//! aoc2024-d23, fast: names as codes `26 * a + b` (0..676), the adjacency of
//! each code as a bit set of 11 64-bit words, and Bron–Kerbosch over bit sets.

use std::{env, fs};

const N: usize = 676;
const W: usize = N.div_ceil(64);
/// The codes of names starting with `t`: `26 * 19 ..= 26 * 19 + 25`.
const T_FIRST: usize = 26 * 19;

type Set = [u64; W];

fn count(s: &Set) -> u32 {
    s.iter().map(|w| w.count_ones()).sum()
}

fn and(a: &Set, b: &Set) -> Set {
    std::array::from_fn(|k| a[k] & b[k])
}

/// Calls `f` with every member of `s`, in increasing order.
fn each(s: &Set, mut f: impl FnMut(usize)) {
    for (k, &word) in s.iter().enumerate() {
        let mut w = word;
        while w != 0 {
            f(k * 64 + w.trailing_zeros() as usize);
            w &= w - 1;
        }
    }
}

/// Bron–Kerbosch with pivoting: keeps in `best` the largest maximal clique
/// that extends `r` with members of `p` and none of `x`.
fn bron_kerbosch(adj: &[Set], r: &mut Vec<usize>, mut p: Set, mut x: Set, best: &mut Vec<usize>) {
    if p == [0; W] {
        if x == [0; W] && r.len() > best.len() {
            best.clone_from(r);
        }
        return;
    }
    let (mut pivot, mut most) = (0, 0);
    let px: Set = std::array::from_fn(|k| p[k] | x[k]);
    each(&px, |u| {
        let c = count(&and(&p, &adj[u]));
        if c >= most {
            (pivot, most) = (u, c);
        }
    });
    let candidates: Set = std::array::from_fn(|k| p[k] & !adj[pivot][k]);
    each(&candidates, |v| {
        r.push(v);
        bron_kerbosch(adj, r, and(&p, &adj[v]), and(&x, &adj[v]), best);
        r.pop();
        p[v / 64] &= !(1 << (v % 64));
        x[v / 64] |= 1 << (v % 64);
    });
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d23 <input>");
    let text = fs::read(path).expect("read input");
    let mut adj = vec![[0u64; W]; N];
    let mut links = Vec::with_capacity(text.len() / 6);
    let mut everyone = [0u64; W];
    for line in text.split(|&b| b == b'\n').filter(|l| l.len() >= 5) {
        let code = |i: usize| 26 * usize::from(line[i] - b'a') + usize::from(line[i + 1] - b'a');
        let (a, b) = (code(0), code(3));
        adj[a][b / 64] |= 1 << (b % 64);
        adj[b][a / 64] |= 1 << (a % 64);
        everyone[a / 64] |= 1 << (a % 64);
        everyone[b / 64] |= 1 << (b % 64);
        links.push((a.min(b), a.max(b)));
    }
    let is_t = |c: usize| (T_FIRST..T_FIRST + 26).contains(&c);
    let mut triangles = 0;
    for &(a, b) in &links {
        let t = is_t(a) || is_t(b);
        each(&and(&adj[a], &adj[b]), |c| {
            if c > b && (t || is_t(c)) {
                triangles += 1;
            }
        });
    }
    let mut best = Vec::new();
    bron_kerbosch(&adj, &mut Vec::new(), everyone, [0; W], &mut best);
    best.sort_unstable();
    let checksum: usize = best.iter().zip(1..).map(|(&c, i)| i * c).sum();
    println!("{triangles} {} {checksum}", best.len());
}
