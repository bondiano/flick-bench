//! render-layout, idiomatic: a vector of node structs, each with its own
//! child list; sizes and positions are fields of the node.

use std::{env, fs};

const P: u64 = 1_000_003;

#[derive(Clone, Copy, PartialEq)]
enum Axis {
    Row,
    Column,
}

struct Node {
    parent: usize,
    axis: Axis,
    w: u64,
    h: u64,
    pad: u64,
    gap: u64,
    children: Vec<usize>,
    width: u64,
    height: u64,
    x: u64,
    y: u64,
}

struct Rng {
    state: u64,
}

impl Rng {
    fn below(&mut self, k: u64) -> u64 {
        self.state = self.state * 48_271 % 2_147_483_647;
        self.state % k
    }
}

/// The size of node `v` from its children's current sizes.
fn measure(nodes: &[Node], v: usize) -> (u64, u64) {
    let node = &nodes[v];
    if node.children.is_empty() {
        return (node.w, node.h);
    }
    let gaps = node.gap * (node.children.len() as u64 - 1);
    let edge = 2 * node.pad;
    let kids = node.children.iter().map(|&c| &nodes[c]);
    match node.axis {
        Axis::Row => (
            edge + gaps + kids.clone().map(|c| c.width).sum::<u64>(),
            edge + kids.map(|c| c.height).max().unwrap_or(0),
        ),
        Axis::Column => (
            edge + kids.clone().map(|c| c.width).max().unwrap_or(0),
            edge + gaps + kids.map(|c| c.height).sum::<u64>(),
        ),
    }
}

fn update(nodes: &mut [Node], v: usize) {
    let (width, height) = measure(nodes, v);
    nodes[v].width = width;
    nodes[v].height = height;
}

/// Places the children of `v` inside it.
fn place_children(nodes: &mut [Node], v: usize) {
    let (axis, pad, gap) = (nodes[v].axis, nodes[v].pad, nodes[v].gap);
    let (mut x, mut y) = (nodes[v].x + pad, nodes[v].y + pad);
    for i in 0..nodes[v].children.len() {
        let c = nodes[v].children[i];
        nodes[c].x = x;
        nodes[c].y = y;
        match axis {
            Axis::Row => x += nodes[c].width + gap,
            Axis::Column => y += nodes[c].height + gap,
        }
    }
}

fn main() {
    let path = env::args().nth(1).expect("usage: render-layout <input>");
    let text = fs::read_to_string(path).expect("read input");
    let nums: Vec<u64> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (seed, n, edits) = (nums[0], nums[1] as usize, nums[2]);
    let mut rng = Rng { state: seed };
    let mut nodes: Vec<Node> = Vec::with_capacity(n);
    for i in 0..n {
        let parent = if i > 0 {
            rng.below(i as u64) as usize
        } else {
            0
        };
        let axis = if rng.below(2) == 0 {
            Axis::Row
        } else {
            Axis::Column
        };
        let w = 1 + rng.below(100);
        let h = 1 + rng.below(30);
        let pad = rng.below(5);
        let gap = rng.below(4);
        nodes.push(Node {
            parent,
            axis,
            w,
            h,
            pad,
            gap,
            children: Vec::new(),
            width: 0,
            height: 0,
            x: 0,
            y: 0,
        });
        if i > 0 {
            nodes[parent].children.push(i);
        }
    }
    // A parent's id is below its children's: decreasing ids is bottom-up.
    for v in (0..n).rev() {
        update(&mut nodes, v);
    }
    let mut s = 0;
    for _ in 0..edits {
        let v = rng.below(n as u64) as usize;
        if nodes[v].children.is_empty() {
            nodes[v].w = 1 + rng.below(100);
            nodes[v].h = 1 + rng.below(30);
        } else {
            nodes[v].gap = rng.below(4);
        }
        let mut u = v;
        loop {
            update(&mut nodes, u);
            if u == 0 {
                break;
            }
            u = nodes[u].parent;
        }
        s = (s + nodes[0].width * 31 + nodes[0].height) % P;
    }
    // Increasing ids is top-down.
    for v in 0..n {
        place_children(&mut nodes, v);
    }
    let d = nodes.iter().fold(0, |d, v| {
        (d + v.x * 31 + v.y * 17 + v.width * 7 + v.height) % P
    });
    println!("{s} {d}");
}
