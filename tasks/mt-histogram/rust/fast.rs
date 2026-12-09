//! mt-histogram, fast: per-worker fixed arrays, Mersenne reduction for the
//! minstd step and a mask for `mod 1024`.

use std::{env, fs, thread};

const M: u64 = 2_147_483_647;
const P: u64 = 1_000_003;

#[inline]
fn step(s: u64) -> u64 {
    let x = s * 48_271;
    let r = (x & M) + (x >> 31);
    if r >= M { r - M } else { r }
}

fn main() {
    let args: Vec<String> = env::args().collect();
    let text = fs::read_to_string(&args[1]).expect("read input");
    let threads: usize = args.get(2).map_or(1, |t| t.parse().expect("thread count"));
    let nums: Vec<u64> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (seed, chunks, per_chunk) = (nums[0], nums[1] as usize, nums[2]);
    let partials: Vec<([u64; 1024], u64)> = thread::scope(|scope| {
        let handles: Vec<_> = (0..threads)
            .map(|w| {
                scope.spawn(move || {
                    let mut hist = [0u64; 1024];
                    let mut acc = 0u64;
                    for c in (w..chunks).step_by(threads) {
                        let mut s = 1 + (seed + c as u64 * 7919) % (M - 1);
                        for _ in 0..per_chunk {
                            s = step(s);
                            hist[(s & 1023) as usize] += 1;
                            acc = (acc + (s % P) * (s % 1009)) % P;
                        }
                    }
                    (hist, acc)
                })
            })
            .collect();
        handles
            .into_iter()
            .map(|h| h.join().expect("worker"))
            .collect()
    });
    let mut hist = [0u64; 1024];
    let mut acc = 0;
    for (part, a) in &partials {
        for (total, n) in hist.iter_mut().zip(part) {
            *total += n;
        }
        acc = (acc + a) % P;
    }
    let h = hist
        .iter()
        .enumerate()
        .fold(0, |h, (b, &n)| (h + (n % P) * (b as u64 + 1)) % P);
    println!("{h} {acc}");
}
