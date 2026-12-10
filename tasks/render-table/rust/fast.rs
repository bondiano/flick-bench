//! render-table, fast: rows in flat column arrays; one pass per query keeps
//! the best `k` in a bounded max-heap of packed `(cost << 32) | id` keys and
//! adds into 16 per-category accumulators.

use std::collections::BinaryHeap;
use std::{env, fs};

const P: u64 = 1_000_003;

fn main() {
    let path = env::args().nth(1).expect("usage: render-table <input>");
    let text = fs::read_to_string(path).expect("read input");
    let nums: Vec<u64> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (mut state, n, queries) = (nums[0], nums[1] as usize, nums[2]);
    let mut below = |k: u64| {
        state = state * 48_271 % 2_147_483_647;
        (state % k) as u32
    };
    let mut category = Vec::with_capacity(n);
    let mut price = Vec::with_capacity(n);
    let mut qty = Vec::with_capacity(n);
    let mut day = Vec::with_capacity(n);
    for _ in 0..n {
        category.push(below(16));
        price.push(1 + below(100_000));
        qty.push(below(100));
        day.push(below(365));
    }
    // Sort costs, smaller first: descending price, descending qty, ascending day.
    let costs: [Vec<u32>; 3] = [
        price.iter().map(|&p| 100_000 - p).collect(),
        qty.iter().map(|&q| 99 - q).collect(),
        day.clone(),
    ];
    let mut heap: BinaryHeap<u64> = BinaryHeap::with_capacity(64);
    let (mut a, mut b) = (0, 0);
    for _ in 0..queries {
        let mask = 1 + below(65_535);
        let lo = below(365);
        let hi = lo + below(365 - lo as u64);
        let k = 1 + below(50) as usize;
        let cost = &costs[below(3) as usize];
        let mut acc = [0u64; 16];
        for i in 0..n {
            let (c, d) = (category[i], day[i]);
            if mask >> c & 1 == 0 || d < lo || d > hi {
                continue;
            }
            acc[c as usize] += u64::from(price[i]) * u64::from(qty[i]);
            let x = u64::from(cost[i]) << 32 | i as u64;
            if heap.len() < k {
                heap.push(x);
            } else if let Some(mut top) = heap.peek_mut()
                && x < *top
            {
                *top = x;
            }
        }
        let mut page = heap.into_sorted_vec();
        for (j, &x) in page.iter().enumerate() {
            a = (a + (j as u64 + 1) * ((x & 0xffff_ffff) + 1)) % P;
        }
        for (c, &s) in acc.iter().enumerate() {
            b = (b + (c as u64 + 1) * (s % P)) % P;
        }
        page.clear();
        heap = BinaryHeap::from(page);
    }
    println!("{a} {b}");
}
