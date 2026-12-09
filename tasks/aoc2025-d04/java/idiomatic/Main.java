// aoc2025-d04, idiomatic: a hash set of roll position records, a hash map of neighbour counts and
// an ArrayDeque as the queue.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayDeque;
import java.util.Arrays;
import java.util.Deque;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

public class Main {
    static final int[][] OFFSETS = {
        {-1, -1}, {0, -1}, {1, -1}, {-1, 0}, {1, 0}, {-1, 1}, {0, 1}, {1, 1}
    };

    record Pos(int x, int y) {}

    /** The rolls around p. */
    static List<Pos> near(Set<Pos> rolls, Pos p) {
        return Arrays.stream(OFFSETS)
                .map(d -> new Pos(p.x() + d[0], p.y() + d[1]))
                .filter(rolls::contains)
                .toList();
    }

    public static void main(String[] args) throws IOException {
        List<String> rows = Files.readAllLines(Path.of(args[0]));
        Set<Pos> rolls = new HashSet<>();
        for (int y = 0; y < rows.size(); y++) {
            String row = rows.get(y);
            for (int x = 0; x < row.length(); x++) {
                if (row.charAt(x) == '@') {
                    rolls.add(new Pos(x, y));
                }
            }
        }
        Map<Pos, Integer> counts = new HashMap<>();
        Deque<Pos> queue = new ArrayDeque<>();
        for (Pos p : rolls) {
            int c = near(rolls, p).size();
            counts.put(p, c);
            if (c < 4) {
                queue.add(p);
            }
        }
        int accessible = queue.size();
        int removed = 0;
        while (!queue.isEmpty()) {
            Pos p = queue.poll();
            rolls.remove(p);
            removed++;
            for (Pos n : near(rolls, p)) {
                int c = counts.merge(n, -1, Integer::sum);
                if (c == 3) {
                    queue.add(n);
                }
            }
        }
        System.out.println(accessible + " " + removed);
    }
}
