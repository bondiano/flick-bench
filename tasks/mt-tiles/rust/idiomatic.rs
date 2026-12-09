//! mt-tiles, idiomatic: scoped threads, row `py` goes to worker `py mod T`,
//! an escape function per pixel, partial `(S, N)` combined after join.

use std::{env, fs, thread};

const P: u32 = 1_000_003;

/// The escape count of the fixed-point point `(cx, cy)`.
fn escape(cx: i32, cy: i32, maxiter: u32) -> u32 {
    let (mut x, mut y) = (0i32, 0i32);
    for i in 0..maxiter {
        let (x2, y2) = ((x * x) >> 12, (y * y) >> 12);
        if x2 + y2 > 16384 {
            return i;
        }
        y = ((2 * x * y) >> 12) + cy;
        x = x2 - y2 + cx;
    }
    maxiter
}

fn main() {
    let args: Vec<String> = env::args().collect();
    let text = fs::read_to_string(&args[1]).expect("read input");
    let threads: usize = args.get(2).map_or(1, |t| t.parse().expect("thread count"));
    let nums: Vec<i32> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (width, height, maxiter) = (nums[0], nums[1], nums[2] as u32);
    let partials: Vec<(u32, u32)> = thread::scope(|scope| {
        let handles: Vec<_> = (0..threads)
            .map(|w| {
                scope.spawn(move || {
                    (w as i32..height)
                        .step_by(threads)
                        .flat_map(|py| {
                            let cy = -6144 + py * 12288 / height;
                            (0..width)
                                .map(move |px| escape(-10240 + px * 14336 / width, cy, maxiter))
                        })
                        .fold((0, 0), |(s, n), count| {
                            ((s + count) % P, n + u32::from(count == maxiter))
                        })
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
