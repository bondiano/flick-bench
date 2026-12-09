// aoc2024-d20, idiomatic: a HashMap from track points to their distance from the start, and a
// scan of the diamond around every track cell.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class Main {
    static final int MIN_SAVING = 100;

    record Point(int x, int y) {}

    static Point find(List<String> rows, char c) {
        for (int y = 0; y < rows.size(); y++) {
            int x = rows.get(y).indexOf(c);
            if (x >= 0) {
                return new Point(x, y);
            }
        }
        throw new IllegalStateException("no " + c);
    }

    /** The distance of every track cell, by one walk from S to E. */
    static Map<Point, Integer> distances(List<String> rows) {
        Point start = find(rows, 'S');
        Point end = find(rows, 'E');
        Map<Point, Integer> dist = new HashMap<>();
        dist.put(start, 0);
        Point prev = start;
        Point cur = start;
        while (!cur.equals(end)) {
            int x = cur.x();
            int y = cur.y();
            for (Point p : List.of(new Point(x + 1, y), new Point(x, y + 1), new Point(x - 1, y), new Point(x, y - 1))) {
                if (!p.equals(prev) && rows.get(p.y()).charAt(p.x()) != '#') {
                    dist.put(p, dist.get(cur) + 1);
                    prev = cur;
                    cur = p;
                    break;
                }
            }
        }
        return dist;
    }

    /** The number of shortcuts of at most {@code radius} steps that save at least MIN_SAVING. */
    static int shortcuts(Map<Point, Integer> dist, int radius) {
        int count = 0;
        for (Map.Entry<Point, Integer> e : dist.entrySet()) {
            Point a = e.getKey();
            int from = e.getValue();
            for (int dy = -radius; dy <= radius; dy++) {
                int rest = radius - Math.abs(dy);
                for (int dx = -rest; dx <= rest; dx++) {
                    Integer to = dist.get(new Point(a.x() + dx, a.y() + dy));
                    if (to != null && to - from - Math.abs(dx) - Math.abs(dy) >= MIN_SAVING) {
                        count++;
                    }
                }
            }
        }
        return count;
    }

    public static void main(String[] args) throws IOException {
        List<String> rows = Files.readAllLines(Path.of(args[0])).stream().filter(l -> !l.isEmpty()).toList();
        Map<Point, Integer> dist = distances(rows);
        System.out.println(shortcuts(dist, 2) + " " + shortcuts(dist, 20));
    }
}
