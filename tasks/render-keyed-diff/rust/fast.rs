//! render-keyed-diff, fast: rows are dense ids; labels, versions and old
//! positions live in arrays indexed by id with generation stamps, buffers are
//! reused, and an update bumps a version instead of comparing strings.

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

struct Store {
    state: u64,
    labels: Vec<String>,
    version: Vec<u32>,
}

impl Store {
    fn below(&mut self, k: u64) -> u64 {
        self.state = self.state * 48_271 % 2_147_483_647;
        self.state % k
    }

    fn new_row(&mut self) -> u32 {
        let a = self.below(20) as usize;
        let c = self.below(10) as usize;
        let n = self.below(12) as usize;
        let mut label = String::with_capacity(32);
        label.push_str(ADJ[a]);
        label.push(' ');
        label.push_str(COLOUR[c]);
        label.push(' ');
        label.push_str(NOUN[n]);
        self.labels.push(label);
        self.version.push(0);
        (self.labels.len() - 1) as u32
    }
}

struct Differ {
    generation: u32,
    old_stamp: Vec<u32>,
    new_stamp: Vec<u32>,
    old_pos: Vec<u32>,
    old_version: Vec<u32>,
    kept: Vec<u32>,
    tails: Vec<u32>,
    totals: [u64; 4],
}

impl Differ {
    /// Grows the id-indexed arrays to cover every id created so far.
    fn cover(&mut self, store: &Store) {
        let size = store.labels.len();
        for v in [
            &mut self.old_stamp,
            &mut self.new_stamp,
            &mut self.old_pos,
            &mut self.old_version,
        ] {
            if v.len() < size {
                v.resize(size.next_power_of_two(), 0);
            }
        }
    }

    fn snapshot(&mut self, list: &[u32], store: &Store) {
        self.generation += 1;
        self.cover(store);
        for (i, &id) in list.iter().enumerate() {
            let id = id as usize;
            self.old_stamp[id] = self.generation;
            self.old_pos[id] = i as u32;
            self.old_version[id] = store.version[id];
        }
    }

    fn diff(&mut self, old: &[u32], new: &[u32], store: &Store) {
        self.cover(store);
        let g = self.generation;
        for &id in new {
            self.new_stamp[id as usize] = g;
        }
        self.totals[1] += old
            .iter()
            .filter(|&&id| self.new_stamp[id as usize] != g)
            .count() as u64;
        self.kept.clear();
        for &id in new {
            let id = id as usize;
            if self.old_stamp[id] != g {
                self.totals[0] += 1;
            } else {
                if self.old_version[id] != store.version[id] {
                    self.totals[2] += 1;
                }
                self.kept.push(self.old_pos[id]);
            }
        }
        self.tails.clear();
        for &v in &self.kept {
            let pos = self.tails.partition_point(|&t| t < v);
            if pos == self.tails.len() {
                self.tails.push(v);
            } else {
                self.tails[pos] = v;
            }
        }
        self.totals[3] += (self.kept.len() - self.tails.len()) as u64;
    }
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
    // Ids start at 1: slot 0 is a placeholder.
    let mut store = Store {
        state: seed,
        labels: vec![String::new()],
        version: vec![0],
    };
    let mut d = Differ {
        generation: 0,
        old_stamp: Vec::new(),
        new_stamp: Vec::new(),
        old_pos: Vec::new(),
        old_version: Vec::new(),
        kept: Vec::new(),
        tails: Vec::new(),
        totals: [0; 4],
    };
    let mut list: Vec<u32> = Vec::new();
    let mut old: Vec<u32> = Vec::new();
    for _ in 0..rounds {
        for k in 0..8 {
            old.clear();
            old.extend_from_slice(&list);
            d.snapshot(&old, &store);
            match k {
                0 => {
                    list.clear();
                    for _ in 0..n {
                        let id = store.new_row();
                        list.push(id);
                    }
                }
                1 => {
                    for &id in list.iter().step_by(10) {
                        store.labels[id as usize].push_str(" !!!");
                        store.version[id as usize] += 1;
                    }
                }
                2 => {
                    if list.len() >= 4 {
                        let last = list.len() - 2;
                        list.swap(1, last);
                    }
                }
                3 => {
                    if !list.is_empty() {
                        let i = store.below(list.len() as u64) as usize;
                        list.remove(i);
                    }
                }
                4 => {
                    for _ in 0..n {
                        let id = store.new_row();
                        list.push(id);
                    }
                }
                5 => list.sort_by(|&a, &b| store.labels[a as usize].cmp(&store.labels[b as usize])),
                6 => {
                    list.retain(|&id| id % 3 != 0);
                    for _ in 0..10 {
                        let i = store.below(list.len() as u64 + 1) as usize;
                        let id = store.new_row();
                        list.insert(i, id);
                    }
                }
                _ => {
                    if list.len() > 2 * n {
                        list.drain(..list.len() - n);
                    }
                }
            }
            d.diff(&old, &list, &store);
        }
    }
    let mut h = 0u64;
    for &id in &list {
        h = (h * 31 + u64::from(id) % P) % P;
        for b in store.labels[id as usize].bytes() {
            h = (h * 31 + u64::from(b)) % P;
        }
    }
    let t = d.totals;
    println!("{} {} {} {} {}", t[0], t[1], t[2], t[3], h);
}
