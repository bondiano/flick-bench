//! dist-raft, fast: node fields in parallel arrays, all logs in one flat
//! array of packed entries (`ticks` slots per node) with explicit lengths;
//! replication copies only the suffix after the common prefix.

use std::{env, fs};

const P: u64 = 1_000_003;

fn main() {
    let path = env::args().nth(1).expect("usage: dist-raft <input>");
    let text = fs::read_to_string(path).expect("read input");
    let nums: Vec<u64> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (seed, n, ticks, rate) = (nums[0], nums[1] as usize, nums[2], nums[3]);
    let cap = ticks as usize;
    let mut state = seed;
    let mut below = |k: u64| {
        state = state * 48_271 % 2_147_483_647;
        state % k
    };
    let mut term = vec![0u32; n];
    let mut lead = vec![false; n];
    let mut side = vec![0u8; n];
    let mut len = vec![0usize; n];
    let mut commit = vec![0usize; n];
    // an entry is `term << 32 | value`
    let mut log = vec![0u64; n * cap];
    lead[0] = true;
    let mut truncated = 0u64;
    for _ in 0..ticks {
        if below(rate) == 0 {
            for s in side.iter_mut() {
                *s = below(2) as u8;
            }
        }
        let ones: usize = side.iter().map(|&s| s as usize).sum();
        let maj = u8::from(ones > n / 2);

        let (mut high, mut top) = (0, 0);
        for i in 0..n {
            top = top.max(term[i]);
            if side[i] == maj {
                high = high.max(term[i]);
            }
        }
        if !(0..n).any(|i| side[i] == maj && lead[i] && term[i] == high) {
            let (mut cand, mut best) = (n, (0, 0));
            for i in 0..n {
                if side[i] == maj {
                    let last = if len[i] > 0 {
                        (log[i * cap + len[i] - 1] >> 32) as u32
                    } else {
                        0
                    };
                    if cand == n || (last, len[i]) > best {
                        (cand, best) = (i, (last, len[i]));
                    }
                    term[i] = top + 1;
                    lead[i] = false;
                }
            }
            lead[cand] = true;
        }

        for i in 0..n {
            if lead[i] {
                log[i * cap + len[i]] = u64::from(term[i]) << 32 | below(1_000_000);
                len[i] += 1;
            }
        }

        for i in 0..n {
            if !lead[i] {
                continue;
            }
            let (bi, li) = (i * cap, len[i]);
            for j in 0..n {
                if j == i || side[j] != side[i] {
                    continue;
                }
                if term[j] > term[i] {
                    lead[i] = false;
                    break;
                }
                term[j] = term[i];
                lead[j] = false;
                let (bj, lj) = (j * cap, len[j]);
                let mut p = li.min(lj);
                while p > 0 && log[bi + p - 1] >> 32 != log[bj + p - 1] >> 32 {
                    p -= 1;
                }
                truncated += (lj - p) as u64;
                for k in p..li {
                    log[bj + k] = log[bi + k];
                }
                len[j] = li;
            }
        }

        for i in 0..n {
            let l = len[i];
            if lead[i] && side[i] == maj && l > 0 && (log[i * cap + l - 1] >> 32) as u32 == term[i]
            {
                for j in 0..n {
                    if side[j] == maj {
                        commit[j] = l;
                    }
                }
            }
        }
    }
    let c = commit.iter().copied().max().unwrap_or(0);
    let lo = commit.iter().position(|&x| x == c).unwrap_or(0);
    let mut d = 0u64;
    for k in 0..c {
        d = (d + (k as u64 + 1) * (log[lo * cap + k] & 0xffff_ffff)) % P;
    }
    println!("{c} {d} {truncated}");
}
