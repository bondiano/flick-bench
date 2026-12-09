//! Generators for grid and range puzzles: paper rolls, ingredient ranges and
//! beam splitters.

use super::rows;
use crate::prng::Minstd;

/// A square grid of rolls `@` (each cell with probability `percent`%) and
/// empty cells `.`.
pub fn rolls(seed: u64, size: usize, percent: u64) -> String {
    let mut rng = Minstd::new(seed);
    let cells: Vec<u8> = (0..size * size)
        .map(|_| if rng.below(100) < percent { b'@' } else { b'.' })
        .collect();
    rows(&cells, size)
}

/// `ranges` lines `a-b` (inclusive, `1 <= a <= b < 2^47`), clustered so that
/// many overlap, a blank line, then `ids` lines with one id each, about half of
/// them inside some range.
pub fn intervals(seed: u64, ranges: usize, ids: usize) -> String {
    const SPAN: u64 = 1 << 47;
    let mut rng = Minstd::new(seed);
    let centers: Vec<u64> = (0..ranges.div_ceil(4))
        .map(|_| (1 << 42) + wide(&mut rng) % (SPAN - (1 << 43)))
        .collect();
    let spans: Vec<(u64, u64)> = (0..ranges)
        .map(|_| {
            let c = centers[rng.below(centers.len() as u64) as usize];
            let a = c - (1 << 41) + wide(&mut rng) % (1 << 42);
            (a, a + wide(&mut rng) % (1 << 40))
        })
        .collect();
    let mut text = String::new();
    for &(a, b) in &spans {
        text.push_str(&format!("{a}-{b}\n"));
    }
    text.push('\n');
    for _ in 0..ids {
        let id = if rng.below(2) == 0 {
            let (a, b) = spans[rng.below(spans.len() as u64) as usize];
            a + wide(&mut rng) % (b - a + 1)
        } else {
            1 + wide(&mut rng) % (SPAN - 1)
        };
        text.push_str(&format!("{id}\n"));
    }
    text
}

/// A `width` × `height` grid (odd `width`): `S` in the middle of the top row,
/// and on every even row `r = 2k` a splitter `^` with probability 3/4 on each
/// cell at distance `d < k` from the middle with `d + k` odd: the first row
/// has one under `S`, each next row widens by one, splitters on a row never
/// touch, and every one is reachable by a beam.
pub fn splitters(seed: u64, width: usize, height: usize) -> String {
    let mut rng = Minstd::new(seed);
    let w = width | 1;
    let mid = w / 2;
    let mut cells = vec![b'.'; w * height];
    cells[mid] = b'S';
    for r in (2..height).step_by(2) {
        for x in 0..w {
            let (d, k) = (x.abs_diff(mid), r / 2);
            if d < k && !(d + k).is_multiple_of(2) && rng.below(4) != 0 {
                cells[r * w + x] = b'^';
            }
        }
    }
    rows(&cells, w)
}

/// A draw of 62 bits from two minstd values.
fn wide(rng: &mut Minstd) -> u64 {
    rng.next_value() << 31 | rng.next_value()
}

#[cfg(test)]
mod tests {
    use super::{intervals, rolls, splitters};

    #[test]
    fn shapes() {
        let g = rolls(1, 20, 65);
        assert!(
            g.lines()
                .all(|l| l.len() == 20 && l.bytes().all(|b| b == b'@' || b == b'.'))
        );
        let text = intervals(1, 12, 30);
        let (ranges, ids) = text.split_once("\n\n").expect("a blank line");
        assert_eq!(ranges.lines().count(), 12);
        assert!(ranges.lines().all(|l| {
            let (a, b) = l.split_once('-').expect("a-b");
            let (a, b): (u64, u64) = (a.parse().unwrap(), b.parse().unwrap());
            1 <= a && a <= b && b < 1 << 47
        }));
        assert_eq!(ids.lines().count(), 30);
        let grid = splitters(1, 21, 12);
        let s: Vec<&str> = grid.lines().collect();
        assert_eq!(s[0].find('S'), Some(10));
        assert!(s.iter().all(|l| !l.contains("^^")));
        assert!(s[2] == "..........^.........." || s[2] == ".....................");
    }
}
