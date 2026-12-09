// aoc2024-d06, idiomatic: hash sets of position and (position, direction) records.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

public class Main {
    static final int[] DX = {0, 1, 0, -1};
    static final int[] DY = {-1, 0, 1, 0};

    record Pos(int x, int y) {
        Pos step(int dir) {
            return new Pos(x + DX[dir], y + DY[dir]);
        }
    }

    record State(Pos pos, int dir) {}

    record Grid(List<String> rows, int width, int height) {
        boolean inside(Pos p) {
            return p.x() >= 0 && p.y() >= 0 && p.x() < width && p.y() < height;
        }

        boolean blocked(Pos p, Pos extra) {
            return p.equals(extra) || rows.get(p.y()).charAt(p.x()) == '#';
        }
    }

    /** Cells visited by the walk, or null when the walk loops. */
    static Set<Pos> walk(Grid grid, Pos start, Pos extra) {
        Pos pos = start;
        int dir = 0;
        Set<Pos> visited = new HashSet<>();
        Set<State> states = new HashSet<>();
        while (true) {
            visited.add(pos);
            if (!states.add(new State(pos, dir))) {
                return null;
            }
            Pos next = pos.step(dir);
            if (!grid.inside(next)) {
                return visited;
            }
            if (grid.blocked(next, extra)) {
                dir = (dir + 1) % 4;
            } else {
                pos = next;
            }
        }
    }

    public static void main(String[] args) throws IOException {
        List<String> rows = Files.readAllLines(Path.of(args[0]));
        Grid grid = new Grid(rows, rows.get(0).length(), rows.size());
        Pos start = null;
        for (int y = 0; y < grid.height() && start == null; y++) {
            int x = rows.get(y).indexOf('^');
            if (x >= 0) {
                start = new Pos(x, y);
            }
        }
        Set<Pos> path = walk(grid, start, null);
        int loops = 0;
        for (Pos cell : path) {
            if (!cell.equals(start) && walk(grid, start, cell) == null) {
                loops++;
            }
        }
        System.out.println(path.size() + " " + loops);
    }
}
