//! dist-gossip, fast: flat `u32` bit-mask arrays allocated once, the minstd
//! step by Mersenne reduction, a mask for `below(16)`, and a running count of
//! complete nodes kept by injection and delivery.

use std::{env, fs};

const M: u64 = 2_147_483_647;

#[inline]
fn step(s: u64) -> u64 {
    let x = s * 48_271;
    let r = (x & M) + (x >> 31);
    if r >= M { r - M } else { r }
}

fn main() {
    let path = env::args().nth(1).expect("usage: dist-gossip <input>");
    let text = fs::read_to_string(path).expect("read input");
    let nums: Vec<u64> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (nodes, fanout, rumors) = (nums[1] as usize, nums[2], nums[3] as u32);
    let full: u32 = (1 << rumors) - 1;
    let mut s = nums[0];
    let mut known = vec![0u32; nodes];
    let mut incoming = vec![0u32; nodes];
    let (mut complete, mut messages, mut t) = (0usize, 0u64, 0u32);
    loop {
        if t < rumors {
            let k = &mut known[(t as usize * 7919) % nodes];
            let was = *k;
            *k |= 1 << t;
            complete += usize::from(was != full && *k == full);
        }
        for &m in &known {
            if m != 0 {
                for _ in 0..fanout {
                    s = step(s);
                    let j = (s % nodes as u64) as usize;
                    s = step(s);
                    if s & 15 != 0 {
                        incoming[j] |= m;
                    }
                }
                messages += fanout;
            }
        }
        for (k, inc) in known.iter_mut().zip(incoming.iter_mut()) {
            if *inc != 0 {
                let was = *k;
                *k |= *inc;
                *inc = 0;
                complete += usize::from(was != full && *k == full);
            }
        }
        t += 1;
        if t >= rumors && complete == nodes {
            break;
        }
    }
    println!("{t} {messages}");
}
