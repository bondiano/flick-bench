//! mt-tiles, fast: plain scoped threads over interleaved rows, the escape loop
//! inlined with per-worker accumulators and the real parts precomputed once.

use std::{env, fs, thread};

const P: u32 = 1_000_003;

fn main() {
    let args: Vec<String> = env::args().collect();
    let text = fs::read_to_string(&args[1]).expect("read input");
    let threads: usize = args.get(2).map_or(1, |t| t.parse().expect("thread count"));
    let mut nums = text
        .split_whitespace()
        .map(|w| w.parse::<i32>().expect("a number"));
    let mut next = || nums.next().expect("width height maxiter");
    let (width, height, maxiter) = (next(), next(), next());
    let cxs: Vec<i32> = (0..width).map(|px| -10240 + px * 14336 / width).collect();
    let cxs = &cxs;
    let partials: Vec<(u32, u32)> = thread::scope(|scope| {
        let handles: Vec<_> = (0..threads)
            .map(|w| {
                scope.spawn(move || {
                    let (mut s, mut n) = (0u32, 0u32);
                    let mut py = w as i32;
                    while py < height {
                        let cy = -6144 + py * 12288 / height;
                        for &cx in cxs {
                            let (mut x, mut y) = (0i32, 0i32);
                            let mut i = 0;
                            while i < maxiter {
                                let x2 = (x * x) >> 12;
                                let y2 = (y * y) >> 12;
                                if x2 + y2 > 16384 {
                                    break;
                                }
                                y = ((2 * x * y) >> 12) + cy;
                                x = x2 - y2 + cx;
                                i += 1;
                            }
                            s = (s + i as u32) % P;
                            n += u32::from(i == maxiter);
                        }
                        py += threads as i32;
                    }
                    (s, n)
                })
            })
            .collect();
        handles
            .into_iter()
            .map(|h| h.join().expect("worker"))
            .collect()
    });
    let (s, n) = partials
        .iter()
        .fold((0, 0), |(s, n), &(ps, pn)| ((s + ps) % P, n + pn));
    println!("{s} {n}");
}
