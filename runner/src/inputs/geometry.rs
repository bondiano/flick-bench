//! Generators for coordinate puzzles: points in space and a rectilinear
//! polygon.

use std::collections::BTreeSet;

use crate::prng::Minstd;

/// `count` distinct points `x,y,z` with coordinates in `0..max`.
pub fn points3d(seed: u64, count: usize, max: u64) -> String {
    let mut rng = Minstd::new(seed);
    let mut seen = BTreeSet::new();
    let mut text = String::with_capacity(count * 18);
    while seen.len() < count {
        let p = (rng.below(max), rng.below(max), rng.below(max));
        if seen.insert(p) {
            text.push_str(&format!("{},{},{}\n", p.0, p.1, p.2));
        }
    }
    text
}

/// The `8 * steps + 4` corners `x,y` of a simple rectilinear polygon, one per
/// line in order around it; consecutive corners share a row or a column and
/// turn every time. Around a centre, four monotone staircases of `steps`
/// steps join the axis points at distance `radius`; a slot of height
/// `2 * (radius / 25)` is cut from the left side to the centre, so no large
/// inside rectangle spans the middle. Coordinates are shifted to be positive.
pub fn orthogon(seed: u64, steps: usize, radius: u64) -> String {
    let mut rng = Minstd::new(seed);
    let (r, n) = (i64::try_from(radius).expect("radius"), steps.max(2));
    let h = (r / 25).max(1);
    let mut at = (r, 0);
    let mut corners = vec![at];
    let mut go = |dx: i64, dy: i64| {
        at = (at.0 + dx, at.1 + dy);
        corners.push(at);
    };
    for (dy, dx) in split(&mut rng, r, n).into_iter().zip(split(&mut rng, r, n)) {
        go(0, dy);
        go(-dx, 0);
    }
    let (downs, lefts) = (split(&mut rng, r - h, n + 1), split(&mut rng, r, n));
    for (dy, dx) in downs.iter().zip(&lefts) {
        go(0, -dy);
        go(-dx, 0);
    }
    go(0, -downs[n]);
    go(r, 0);
    go(0, -2 * h);
    go(-r, 0);
    for (dy, dx) in split(&mut rng, r - h, n)
        .into_iter()
        .zip(split(&mut rng, r, n))
    {
        go(0, -dy);
        go(dx, 0);
    }
    for (dy, dx) in split(&mut rng, r, n).into_iter().zip(split(&mut rng, r, n)) {
        go(0, dy);
        go(dx, 0);
    }
    assert_eq!(corners.pop(), Some((r, 0)), "the walk closes");
    let shift = r + 1000;
    corners
        .iter()
        .map(|(x, y)| format!("{},{}\n", x + shift, y + shift))
        .collect()
}

/// `total` split into `parts` positive integers at random cut points.
fn split(rng: &mut Minstd, total: i64, parts: usize) -> Vec<i64> {
    assert!(total >= parts as i64, "too many parts");
    let mut cuts = BTreeSet::new();
    while cuts.len() + 1 < parts {
        cuts.insert(1 + rng.below(total as u64 - 1) as i64);
    }
    let mut prev = 0;
    cuts.into_iter()
        .chain([total])
        .map(|c| c - std::mem::replace(&mut prev, c))
        .collect()
}

#[cfg(test)]
mod tests {
    use super::{orthogon, points3d};

    #[test]
    fn points_are_distinct() {
        let text = points3d(1, 200, 50);
        let set: std::collections::BTreeSet<&str> = text.lines().collect();
        assert_eq!(set.len(), 200);
    }

    #[test]
    fn polygon_is_simple_and_rectilinear() {
        let pts: Vec<(i64, i64)> = orthogon(4, 12, 3000)
            .lines()
            .map(|l| {
                let (x, y) = l.split_once(',').expect("x,y");
                (x.parse().unwrap(), y.parse().unwrap())
            })
            .collect();
        assert_eq!(pts.len(), 8 * 12 + 4);
        let n = pts.len();
        let edge = |i: usize| (pts[i], pts[(i + 1) % n]);
        for i in 0..n {
            let ((a, b), (c, d)) = (edge(i), edge((i + 1) % n));
            assert!(a.0 == b.0 || a.1 == b.1, "rectilinear");
            assert_ne!(a.0 == b.0, c.0 == d.0, "turns at every corner");
        }
        // non-adjacent edges never touch
        let touches = |(p, q): ((i64, i64), (i64, i64)), (r, s): ((i64, i64), (i64, i64))| {
            p.0.min(q.0) <= r.0.max(s.0)
                && r.0.min(s.0) <= p.0.max(q.0)
                && p.1.min(q.1) <= r.1.max(s.1)
                && r.1.min(s.1) <= p.1.max(q.1)
        };
        for i in 0..n {
            for j in i + 2..n {
                if (j + 1) % n != i {
                    assert!(!touches(edge(i), edge(j)), "edges {i} and {j} touch");
                }
            }
        }
    }
}
