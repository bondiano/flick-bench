//! aoc2024-d23, idiomatic: a hash map from each name to the hash set of its
//! neighbours' names; Bron–Kerbosch over hash sets.

use std::collections::{HashMap, HashSet};
use std::{env, fs};

type Graph<'a> = HashMap<&'a str, HashSet<&'a str>>;

/// Bron–Kerbosch with pivoting: keeps in `best` the largest maximal clique
/// that extends `r` with members of `p` and none of `x`.
fn bron_kerbosch<'a>(
    graph: &Graph<'a>,
    r: &mut Vec<&'a str>,
    mut p: HashSet<&'a str>,
    mut x: HashSet<&'a str>,
    best: &mut Vec<&'a str>,
) {
    if p.is_empty() {
        if x.is_empty() && r.len() > best.len() {
            best.clone_from(r);
        }
        return;
    }
    let pivot = *p
        .union(&x)
        .max_by_key(|u| p.intersection(&graph[*u]).count())
        .expect("a pivot");
    let candidates: Vec<&str> = p.difference(&graph[pivot]).copied().collect();
    for v in candidates {
        let near = &graph[v];
        r.push(v);
        let p_v = p.intersection(near).copied().collect();
        let x_v = x.intersection(near).copied().collect();
        bron_kerbosch(graph, r, p_v, x_v, best);
        r.pop();
        p.remove(v);
        x.insert(v);
    }
}

/// `26 * (first letter - 'a') + (second letter - 'a')`.
fn code(name: &str) -> usize {
    let b = name.as_bytes();
    26 * usize::from(b[0] - b'a') + usize::from(b[1] - b'a')
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d23 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let mut graph = Graph::new();
    let mut links = Vec::new();
    for line in text.lines() {
        let (a, b) = line.split_once('-').expect("a link");
        graph.entry(a).or_default().insert(b);
        graph.entry(b).or_default().insert(a);
        links.push((a.min(b), a.max(b)));
    }
    let triangles: usize = links
        .iter()
        .map(|&(a, b)| {
            graph[a]
                .intersection(&graph[b])
                .filter(|&&c| c > b && [a, b, c].iter().any(|n| n.starts_with('t')))
                .count()
        })
        .sum();
    let mut best = Vec::new();
    let everyone = graph.keys().copied().collect();
    bron_kerbosch(&graph, &mut Vec::new(), everyone, HashSet::new(), &mut best);
    best.sort_unstable();
    let checksum: usize = best.iter().zip(1..).map(|(name, i)| i * code(name)).sum();
    println!("{triangles} {} {checksum}", best.len());
}
