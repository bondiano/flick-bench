//! aoc2025-d11, idiomatic: hash maps from names to outputs, incoming counts
//! and path counts; one topological order by Kahn's algorithm.

use std::collections::{HashMap, VecDeque};
use std::{env, fs};

const P: u32 = 1_000_003;

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2025-d11 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let mut outputs: HashMap<&str, Vec<&str>> = HashMap::new();
    let mut incoming: HashMap<&str, usize> = HashMap::new();
    for line in text.lines() {
        let (name, rest) = line.split_once(": ").expect("a device line");
        let outs: Vec<&str> = rest.split(' ').collect();
        incoming.entry(name).or_insert(0);
        for &o in &outs {
            *incoming.entry(o).or_insert(0) += 1;
        }
        outputs.insert(name, outs);
    }
    let mut queue: VecDeque<&str> = incoming
        .iter()
        .filter(|&(_, &n)| n == 0)
        .map(|(&name, _)| name)
        .collect();
    let mut order = Vec::with_capacity(incoming.len());
    while let Some(name) = queue.pop_front() {
        order.push(name);
        for &o in outputs.get(name).into_iter().flatten() {
            let n = incoming.get_mut(o).expect("a counted device");
            *n -= 1;
            if *n == 0 {
                queue.push_back(o);
            }
        }
    }
    // part 1: paths from `you`
    let mut paths: HashMap<&str, u32> = HashMap::from([("you", 1)]);
    // part 2: paths from `svr` by visited set: none, dac, fft, both
    let mut states: HashMap<&str, [u32; 4]> = HashMap::from([("svr", [1, 0, 0, 0])]);
    for &name in &order {
        let here = paths.get(name).copied().unwrap_or(0);
        let from = states.get(name).copied().unwrap_or_default();
        for &o in outputs.get(name).into_iter().flatten() {
            let p = paths.entry(o).or_insert(0);
            *p = (*p + here) % P;
            let bit = match o {
                "dac" => 1,
                "fft" => 2,
                _ => 0,
            };
            let to = states.entry(o).or_default();
            for (seen, &count) in from.iter().enumerate() {
                let slot = &mut to[seen | bit];
                *slot = (*slot + count) % P;
            }
        }
    }
    let part1 = paths.get("out").copied().unwrap_or(0);
    let part2 = states.get("out").map_or(0, |s| s[3]);
    println!("{part1} {part2}");
}
