//! mt-pipeline, fast: the idiomatic pipeline with batches of 256 values per
//! message (workers rewrite a batch in place and pass it on), the Mersenne
//! reduction for the minstd step and a mask for `mod 1024`.

use std::sync::Mutex;
use std::sync::mpsc::sync_channel;
use std::{env, fs, thread};

const M: u64 = 2_147_483_647;
const P: u64 = 1_000_003;
const BATCH: u64 = 256;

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
    let (seed, items, capacity) = (nums[0], nums[1], nums[2] as usize);
    let (a_tx, a_rx) = sync_channel::<Vec<u64>>(capacity);
    let (b_tx, b_rx) = sync_channel::<Vec<u64>>(capacity);
    let a_rx = Mutex::new(a_rx);
    let (hist, acc) = thread::scope(|scope| {
        scope.spawn(move || {
            let mut s = seed;
            let mut left = items;
            while left > 0 {
                let n = left.min(BATCH);
                let mut batch = Vec::with_capacity(n as usize);
                for _ in 0..n {
                    s = step(s);
                    batch.push(s);
                }
                a_tx.send(batch).expect("a worker is alive");
                left -= n;
            }
        });
        for _ in 0..threads {
            let (a_rx, b_tx) = (&a_rx, b_tx.clone());
            scope.spawn(move || {
                loop {
                    let batch = a_rx.lock().expect("A's receiver").recv();
                    let Ok(mut batch) = batch else { break };
                    for v in &mut batch {
                        let mut w = *v;
                        for _ in 0..32 {
                            w = step(w);
                        }
                        *v = w;
                    }
                    b_tx.send(batch).expect("the consumer is alive");
                }
            });
        }
        drop(b_tx);
        let mut hist = [0u64; 1024];
        let mut acc = 0;
        for batch in b_rx {
            for w in batch {
                hist[(w & 1023) as usize] += 1;
                acc = (acc + (w % P) * (w % 1009)) % P;
            }
        }
        (hist, acc)
    });
    let h = hist
        .iter()
        .enumerate()
        .fold(0, |h, (b, &n)| (h + (n % P) * (b as u64 + 1)) % P);
    println!("{h} {acc}");
}
