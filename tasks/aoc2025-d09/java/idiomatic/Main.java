// aoc2025-d09, idiomatic: compressed coordinates with a hash map from coordinate
// to index, cell flags and prefix sums as arrays of rows, and every pair of red
// tiles.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeSet;

public class Main {
    record Tile(int x, int y) {}

    /** A vertical edge of the polygon: its column and lowest and highest rows. */
    record Edge(int x, int lo, int hi) {}

    /**
     * The index of each sorted distinct value c and c + 1 of the coordinates c:
     * compressed cell i is the tile range from the i-th value to the next one.
     */
    static Map<Integer, Integer> compress(List<Integer> coords) {
        TreeSet<Integer> values = new TreeSet<>();
        for (int c : coords) {
            values.add(c);
            values.add(c + 1);
        }
        Map<Integer, Integer> index = new HashMap<>();
        for (int c : values) {
            index.put(c, index.size());
        }
        return index;
    }

    public static void main(String[] args) throws IOException {
        List<Tile> red = new ArrayList<>();
        for (String line : Files.readAllLines(Path.of(args[0]))) {
            if (line.isEmpty()) continue;
            String[] parts = line.split(",");
            red.add(new Tile(Integer.parseInt(parts[0]), Integer.parseInt(parts[1])));
        }
        int n = red.size();
        Map<Integer, Integer> xIndex = compress(red.stream().map(Tile::x).toList());
        Map<Integer, Integer> yIndex = compress(red.stream().map(Tile::y).toList());
        List<Edge> edges = new ArrayList<>();
        for (int i = 0; i < n; i++) {
            Tile a = red.get(i), b = red.get((i + 1) % n);
            if (a.x() == b.x()) edges.add(new Edge(a.x(), Math.min(a.y(), b.y()), Math.max(a.y(), b.y())));
        }

        // A tile of row y is in the polygon when it is in the closure of an inside
        // run of the line just above the row or of the line just below it.
        boolean[][] inside = new boolean[yIndex.size()][xIndex.size()];
        for (Map.Entry<Integer, Integer> row : yIndex.entrySet()) {
            int y = row.getKey();
            for (boolean above : new boolean[] {true, false}) {
                List<Integer> cuts = new ArrayList<>();
                for (Edge e : edges) {
                    if (above ? e.lo() <= y && y < e.hi() : e.lo() < y && y <= e.hi()) cuts.add(e.x());
                }
                cuts.sort(null);
                for (int k = 0; k + 1 < cuts.size(); k += 2) {
                    for (int i = xIndex.get(cuts.get(k)); i <= xIndex.get(cuts.get(k + 1)); i++) {
                        inside[row.getValue()][i] = true;
                    }
                }
            }
        }

        // sums[j][i]: the inside cells in rows ..j - 1 and columns ..i - 1.
        int[][] sums = new int[inside.length + 1][xIndex.size() + 1];
        for (int j = 0; j < inside.length; j++) {
            for (int i = 0; i < inside[j].length; i++) {
                sums[j + 1][i + 1] = sums[j][i + 1] + sums[j + 1][i] - sums[j][i] + (inside[j][i] ? 1 : 0);
            }
        }

        int[] cols = new int[n], rows = new int[n];
        for (int k = 0; k < n; k++) {
            cols[k] = xIndex.get(red.get(k).x());
            rows[k] = yIndex.get(red.get(k).y());
        }
        long part1 = 0, part2 = 0;
        for (int a = 0; a < n; a++) {
            Tile p = red.get(a);
            int pc = cols[a], pr = rows[a];
            for (int b = a + 1; b < n; b++) {
                Tile q = red.get(b);
                long area = (Math.abs(p.x() - q.x()) + 1L) * (Math.abs(p.y() - q.y()) + 1L);
                part1 = Math.max(part1, area);
                int qc = cols[b], qr = rows[b];
                int x0 = Math.min(pc, qc), x1 = Math.max(pc, qc) + 1;
                int y0 = Math.min(pr, qr), y1 = Math.max(pr, qr) + 1;
                int count = sums[y1][x1] - sums[y0][x1] - sums[y1][x0] + sums[y0][x0];
                if (count == (x1 - x0) * (y1 - y0)) part2 = Math.max(part2, area);
            }
        }
        System.out.println(part1 + " " + part2);
    }
}
