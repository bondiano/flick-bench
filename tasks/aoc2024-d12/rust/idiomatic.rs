//! aoc2024-d12, idiomatic: the grid as rows of bytes, a hash set of visited
//! positions and a flood fill with a `Vec` stack.

use std::collections::HashSet;
use std::{env, fs};

const NEIGHBOURS: [(i32, i32); 4] = [(0, -1), (1, 0), (0, 1), (-1, 0)];
const DIAGONALS: [(i32, i32); 4] = [(1, -1), (1, 1), (-1, 1), (-1, -1)];

struct Grid {
    cells: Vec<Vec<u8>>,
    width: i32,
    height: i32,
}

impl Grid {
    fn at(&self, x: i32, y: i32) -> Option<u8> {
        if x < 0 || y < 0 || x >= self.width || y >= self.height {
            None
        } else {
            Some(self.cells[y as usize][x as usize])
        }
    }

    /// The corners of the region at (x, y) that lie on this cell: outer when
    /// both sides towards a diagonal leave the region, inner when both stay
    /// in it but the diagonal cell does not.
    fn corners(&self, x: i32, y: i32) -> u32 {
        let letter = self.at(x, y);
        DIAGONALS
            .iter()
            .filter(|&&(dx, dy)| {
                let side = self.at(x + dx, y) == letter;
                let other = self.at(x, y + dy) == letter;
                let diagonal = self.at(x + dx, y + dy) == letter;
                (!side && !other) || (side && other && !diagonal)
            })
            .count() as u32
    }
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d12 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let cells: Vec<Vec<u8>> = text.lines().map(|l| l.as_bytes().to_vec()).collect();
    let grid = Grid {
        width: cells[0].len() as i32,
        height: cells.len() as i32,
        cells,
    };
    let mut visited = HashSet::new();
    let (mut price, mut discounted) = (0u32, 0u32);
    for y in 0..grid.height {
        for x in 0..grid.width {
            if !visited.insert((x, y)) {
                continue;
            }
            let letter = grid.at(x, y);
            let mut stack = vec![(x, y)];
            let (mut area, mut perimeter, mut sides) = (0, 0, 0);
            while let Some((cx, cy)) = stack.pop() {
                area += 1;
                sides += grid.corners(cx, cy);
                for (dx, dy) in NEIGHBOURS {
                    let next = (cx + dx, cy + dy);
                    if grid.at(next.0, next.1) != letter {
                        perimeter += 1;
                    } else if visited.insert(next) {
                        stack.push(next);
                    }
                }
            }
            price += area * perimeter;
            discounted += area * sides;
        }
    }
    println!("{price} {discounted}");
}
