// aoc2024-d16, idiomatic: PriorityQueue of (cost, state) and hash maps of states to costs.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.PriorityQueue;
import java.util.Set;

public class Main {
    // East, south, west, north: turning right adds 1.
    static final int[] DX = {1, 0, -1, 0};
    static final int[] DY = {0, 1, 0, -1};

    record Point(int x, int y) {}

    record State(int x, int y, int dir) {}

    record Entry(int cost, State state) {}

    final List<String> grid;

    Main(List<String> grid) {
        this.grid = grid;
    }

    Point find(char c) {
        for (int y = 0; y < grid.size(); y++) {
            int x = grid.get(y).indexOf(c);
            if (x >= 0) {
                return new Point(x, y);
            }
        }
        throw new IllegalStateException("no " + c + " in the grid");
    }

    /** The cheapest cost of every reachable state from the seeds; sign is 1 forward, -1 backward. */
    Map<State, Integer> search(List<State> seeds, int sign) {
        Map<State, Integer> dist = new HashMap<>();
        PriorityQueue<Entry> queue = new PriorityQueue<>((a, b) -> Integer.compare(a.cost(), b.cost()));
        for (State s : seeds) {
            dist.put(s, 0);
            queue.add(new Entry(0, s));
        }
        while (!queue.isEmpty()) {
            Entry e = queue.poll();
            State s = e.state();
            int cost = e.cost();
            if (cost > dist.get(s)) {
                continue;
            }
            List<Entry> moves = new ArrayList<>(3);
            moves.add(new Entry(cost + 1000, new State(s.x(), s.y(), (s.dir() + 1) % 4)));
            moves.add(new Entry(cost + 1000, new State(s.x(), s.y(), (s.dir() + 3) % 4)));
            int nx = s.x() + sign * DX[s.dir()];
            int ny = s.y() + sign * DY[s.dir()];
            if (grid.get(ny).charAt(nx) != '#') {
                moves.add(new Entry(cost + 1, new State(nx, ny, s.dir())));
            }
            for (Entry m : moves) {
                Integer old = dist.get(m.state());
                if (old == null || m.cost() < old) {
                    dist.put(m.state(), m.cost());
                    queue.add(m);
                }
            }
        }
        return dist;
    }

    public static void main(String[] args) throws IOException {
        List<String> lines = Files.readAllLines(Path.of(args[0]));
        Main m = new Main(lines.stream().filter(l -> !l.isEmpty()).toList());
        Point start = m.find('S');
        Point end = m.find('E');
        Map<State, Integer> forward = m.search(List.of(new State(start.x(), start.y(), 0)), 1);
        List<State> ends = new ArrayList<>();
        for (int d = 0; d < 4; d++) {
            ends.add(new State(end.x(), end.y(), d));
        }
        Map<State, Integer> backward = m.search(ends, -1);
        int best = ends.stream().filter(forward::containsKey).mapToInt(forward::get).min().orElseThrow();
        Set<Point> tiles = new HashSet<>();
        for (Map.Entry<State, Integer> e : forward.entrySet()) {
            Integer b = backward.get(e.getKey());
            if (b != null && e.getValue() + b == best) {
                tiles.add(new Point(e.getKey().x(), e.getKey().y()));
            }
        }
        System.out.println(best + " " + tiles.size());
    }
}
