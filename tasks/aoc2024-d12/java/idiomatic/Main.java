// aoc2024-d12, idiomatic: the grid as rows, a hash set of visited position
// records and a flood fill with an ArrayDeque as the stack.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayDeque;
import java.util.Deque;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

public class Main {
    static final int[][] NEIGHBOURS = {{0, -1}, {1, 0}, {0, 1}, {-1, 0}};
    static final int[][] DIAGONALS = {{1, -1}, {1, 1}, {-1, 1}, {-1, -1}};

    record Pos(int x, int y) {}

    record Grid(List<String> rows, int width, int height) {
        /** The letter at (x, y), or 0 outside the grid. */
        char at(int x, int y) {
            return x >= 0 && y >= 0 && x < width && y < height ? rows.get(y).charAt(x) : 0;
        }

        /**
         * Corners of the region on cell p: outer when both sides towards a diagonal leave the
         * region, inner when both stay in it but the diagonal cell does not.
         */
        int corners(Pos p) {
            char letter = at(p.x(), p.y());
            int n = 0;
            for (int[] d : DIAGONALS) {
                boolean side = at(p.x() + d[0], p.y()) == letter;
                boolean other = at(p.x(), p.y() + d[1]) == letter;
                boolean diagonal = at(p.x() + d[0], p.y() + d[1]) == letter;
                if ((!side && !other) || (side && other && !diagonal)) {
                    n++;
                }
            }
            return n;
        }
    }

    public static void main(String[] args) throws IOException {
        List<String> rows = Files.readAllLines(Path.of(args[0])).stream()
                .filter(line -> !line.isEmpty())
                .toList();
        Grid grid = new Grid(rows, rows.get(0).length(), rows.size());
        Set<Pos> visited = new HashSet<>();
        int price = 0;
        int discounted = 0;
        for (int y = 0; y < grid.height(); y++) {
            for (int x = 0; x < grid.width(); x++) {
                Pos start = new Pos(x, y);
                if (!visited.add(start)) {
                    continue;
                }
                char letter = grid.at(x, y);
                Deque<Pos> stack = new ArrayDeque<>();
                stack.push(start);
                int area = 0;
                int perimeter = 0;
                int sides = 0;
                while (!stack.isEmpty()) {
                    Pos p = stack.pop();
                    area++;
                    sides += grid.corners(p);
                    for (int[] d : NEIGHBOURS) {
                        Pos next = new Pos(p.x() + d[0], p.y() + d[1]);
                        if (grid.at(next.x(), next.y()) != letter) {
                            perimeter++;
                        } else if (visited.add(next)) {
                            stack.push(next);
                        }
                    }
                }
                price += area * perimeter;
                discounted += area * sides;
            }
        }
        System.out.println(price + " " + discounted);
    }
}
