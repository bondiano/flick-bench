//! mt-histogram, idiomatic: scoped threads, chunk `c` goes to worker `c mod T`,
//! partial results merged after join.

use std::{env, fs, thread};

const M: u64 = 2_147_483_647;
const P: u64 = 1_000_003;

struct Partial {
    hist: Vec<u64>,
    acc: u64,
}

fn chunk(seed: u64, c: u64, per_chunk: u64, part: &mut Partial) {
    let mut s = 1 + (seed + c * 7919) % (M - 1);
    for _ in 0..per_chunk {
        s = s * 48_271 % M;
        part.hist[(s % 1024) as usize] += 1;
        part.acc = (part.acc + (s % P) * (s % 1009)) % P;
    }
}

fn main() {
    let args: Vec<String> = env::args().collect();
    let text = fs::read_to_string(&args[1]).expect("read input");
    let threads: u64 = args.get(2).map_or(1, |t| t.parse().expect("thread count"));
    let nums: Vec<u64> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (seed, chunks, per_chunk) = (nums[0], nums[1], nums[2]);
    let partials: Vec<Partial> = thread::scope(|scope| {
        let handles: Vec<_> = (0..threads)
            .map(|w| {
                scope.spawn(move || {
                    let mut part = Partial {
                        hist: vec![0; 1024],
                        acc: 0,
                    };
                    for c in (w..chunks).step_by(threads as usize) {
                        chunk(seed, c, per_chunk, &mut part);
                    }
                    part
                })
            })
            .collect();
        handles
            .into_iter()
            .map(|h| h.join().expect("worker"))
            .collect()
    });
    let mut hist = vec![0u64; 1024];
    let mut acc = 0;
    for part in &partials {
        for (total, n) in hist.iter_mut().zip(&part.hist) {
            *total += n;
        }
        acc = (acc + part.acc) % P;
    }
    let h = hist
        .iter()
        .enumerate()
        .fold(0, |h, (b, &n)| (h + (n % P) * (b as u64 + 1)) % P);
    println!("{h} {acc}");
}
