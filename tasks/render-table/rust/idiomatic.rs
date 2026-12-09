//! render-table, idiomatic: row records; per query a filter, a full sort of
//! the selected rows with a comparator, the first `k`, and a group-by into a
//! map from category to its sum.

use std::cmp::Reverse;
use std::collections::HashMap;
use std::{env, fs};

const P: u64 = 1_000_003;

struct Rng(u64);

impl Rng {
    fn below(&mut self, k: u64) -> u64 {
        self.0 = self.0 * 48_271 % 2_147_483_647;
        self.0 % k
    }
}

struct Row {
    id: u64,
    category: u64,
    price: u64,
    qty: u64,
    day: u64,
}

struct Query {
    mask: u64,
    lo: u64,
    hi: u64,
    k: usize,
    key: u64,
}

/// `(digest, agg)` of one query.
fn answer(rows: &[Row], q: &Query) -> (u64, u64) {
    let mut selected: Vec<&Row> = rows
        .iter()
        .filter(|r| q.mask >> r.category & 1 == 1 && (q.lo..=q.hi).contains(&r.day))
        .collect();
    match q.key {
        0 => selected.sort_by_key(|r| (Reverse(r.price), r.id)),
        1 => selected.sort_by_key(|r| (Reverse(r.qty), r.id)),
        _ => selected.sort_by_key(|r| (r.day, r.id)),
    }
    let digest = selected
        .iter()
        .take(q.k)
        .enumerate()
        .fold(0, |d, (j, r)| (d + (j as u64 + 1) * (r.id + 1)) % P);
    let mut sums: HashMap<u64, u64> = HashMap::new();
    for r in &selected {
        *sums.entry(r.category).or_default() += r.price * r.qty;
    }
    let agg = sums.iter().fold(0, |a, (c, s)| (a + (c + 1) * (s % P)) % P);
    (digest, agg)
}

fn main() {
    let path = env::args().nth(1).expect("usage: render-table <input>");
    let text = fs::read_to_string(path).expect("read input");
    let nums: Vec<u64> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (seed, n, queries) = (nums[0], nums[1], nums[2]);
    let mut rng = Rng(seed);
    let rows: Vec<Row> = (0..n)
        .map(|id| Row {
            id,
            category: rng.below(16),
            price: 1 + rng.below(100_000),
            qty: rng.below(100),
            day: rng.below(365),
        })
        .collect();
    let (mut a, mut b) = (0, 0);
    for _ in 0..queries {
        let mask = 1 + rng.below(65_535);
        let lo = rng.below(365);
        let hi = lo + rng.below(365 - lo);
        let k = 1 + rng.below(50) as usize;
        let key = rng.below(3);
        let query = Query {
            mask,
            lo,
            hi,
            k,
            key,
        };
        let (digest, agg) = answer(&rows, &query);
        a = (a + digest) % P;
        b = (b + agg) % P;
    }
    println!("{a} {b}");
}
