//! render-keyed-diff, idiomatic: row records, a HashMap from id to old index,
//! patience-sorting LIS.

use std::collections::{HashMap, HashSet};
use std::{env, fs};

const ADJ: [&str; 20] = [
    "quick", "silent", "brave", "tiny", "bright", "calm", "eager", "fancy", "gentle", "happy",
    "jolly", "kind", "lively", "merry", "nimble", "odd", "proud", "quiet", "rapid", "witty",
];
const COLOUR: [&str; 10] = [
    "red", "amber", "green", "teal", "blue", "indigo", "violet", "white", "black", "grey",
];
const NOUN: [&str; 12] = [
    "table", "lamp", "river", "cloud", "piano", "garden", "rocket", "pencil", "window", "bridge",
    "candle", "harbor",
];
const P: u64 = 1_000_003;

#[derive(Clone)]
struct Row {
    id: u64,
    label: String,
}

struct Model {
    state: u64,
    next_id: u64,
}

impl Model {
    fn below(&mut self, k: u64) -> u64 {
        self.state = self.state * 48_271 % 2_147_483_647;
        self.state % k
    }

    fn new_row(&mut self) -> Row {
        let a = self.below(20) as usize;
        let c = self.below(10) as usize;
        let n = self.below(12) as usize;
        let id = self.next_id;
        self.next_id += 1;
        Row {
            id,
            label: format!("{} {} {}", ADJ[a], COLOUR[c], NOUN[n]),
        }
    }
}

#[derive(Default)]
struct Totals {
    inserted: u64,
    removed: u64,
    updated: u64,
    moved: u64,
}

fn lis(seq: &[usize]) -> usize {
    let mut tails: Vec<usize> = Vec::new();
    for &v in seq {
        let pos = tails.partition_point(|&t| t < v);
        if pos == tails.len() {
            tails.push(v);
        } else {
            tails[pos] = v;
        }
    }
    tails.len()
}

fn diff(old: &[Row], new: &[Row], totals: &mut Totals) {
    let old_index: HashMap<u64, usize> = old.iter().enumerate().map(|(i, r)| (r.id, i)).collect();
    let new_ids: HashSet<u64> = new.iter().map(|r| r.id).collect();
    totals.removed += old.iter().filter(|r| !new_ids.contains(&r.id)).count() as u64;
    let mut kept = Vec::new();
    for row in new {
        match old_index.get(&row.id) {
            None => totals.inserted += 1,
            Some(&i) => {
                if old[i].label != row.label {
                    totals.updated += 1;
                }
                kept.push(i);
            }
        }
    }
    totals.moved += (kept.len() - lis(&kept)) as u64;
}

fn main() {
    let path = env::args()
        .nth(1)
        .expect("usage: render-keyed-diff <input>");
    let text = fs::read_to_string(path).expect("read input");
    let nums: Vec<u64> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (seed, n, rounds) = (nums[0], nums[1] as usize, nums[2]);
    let mut model = Model {
        state: seed,
        next_id: 1,
    };
    let mut list: Vec<Row> = Vec::new();
    let mut totals = Totals::default();
    for _ in 0..rounds {
        for k in 0..8 {
            let old = list.clone();
            match k {
                0 => list = (0..n).map(|_| model.new_row()).collect(),
                1 => list
                    .iter_mut()
                    .step_by(10)
                    .for_each(|r| r.label.push_str(" !!!")),
                2 => {
                    if list.len() >= 4 {
                        let last = list.len() - 2;
                        list.swap(1, last);
                    }
                }
                3 => {
                    if !list.is_empty() {
                        let i = model.below(list.len() as u64) as usize;
                        list.remove(i);
                    }
                }
                4 => {
                    let rows: Vec<Row> = (0..n).map(|_| model.new_row()).collect();
                    list.extend(rows);
                }
                5 => list.sort_by(|a, b| a.label.cmp(&b.label)),
                6 => {
                    list.retain(|r| r.id % 3 != 0);
                    for _ in 0..10 {
                        let i = model.below(list.len() as u64 + 1) as usize;
                        let row = model.new_row();
                        list.insert(i, row);
                    }
                }
                _ => {
                    if list.len() > 2 * n {
                        list.drain(..list.len() - n);
                    }
                }
            }
            diff(&old, &list, &mut totals);
        }
    }
    let mut h = 0u64;
    for row in &list {
        h = (h * 31 + row.id % P) % P;
        for b in row.label.bytes() {
            h = (h * 31 + u64::from(b)) % P;
        }
    }
    println!(
        "{} {} {} {} {}",
        totals.inserted, totals.removed, totals.updated, totals.moved, h
    );
}
