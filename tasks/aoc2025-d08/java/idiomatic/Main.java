// aoc2025-d08, idiomatic: pairs as records sorted by (distance, i, j) with a
// comparator, then a union-find with path compression and union by size.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;

public class Main {
    record Point(long x, long y, long z) {
        long distance(Point o) {
            long dx = x - o.x, dy = y - o.y, dz = z - o.z;
            return dx * dx + dy * dy + dz * dz;
        }
    }

    record Pair(long dist, int i, int j) {}

    static class Circuits {
        final int[] parent;
        final int[] size;
        int count;

        Circuits(int n) {
            parent = new int[n];
            size = new int[n];
            for (int i = 0; i < n; i++) {
                parent[i] = i;
                size[i] = 1;
            }
            count = n;
        }

        int find(int i) {
            if (parent[i] != i) {
                parent[i] = find(parent[i]);
            }
            return parent[i];
        }

        /** Joins the circuits of a and b; whether they were different. */
        boolean union(int a, int b) {
            int x = find(a), y = find(b);
            if (x == y) {
                return false;
            }
            if (size[x] < size[y]) {
                int t = x;
                x = y;
                y = t;
            }
            parent[y] = x;
            size[x] += size[y];
            count--;
            return true;
        }

        /** The product of the sizes of the three largest circuits. */
        int top3() {
            int[] sizes = new int[parent.length];
            int roots = 0;
            for (int i = 0; i < parent.length; i++) {
                if (parent[i] == i) {
                    sizes[roots++] = size[i];
                }
            }
            sizes = Arrays.copyOf(sizes, roots);
            Arrays.sort(sizes);
            return sizes[roots - 1] * sizes[roots - 2] * sizes[roots - 3];
        }
    }

    public static void main(String[] args) throws IOException {
        List<Point> boxes = new ArrayList<>();
        for (String line : Files.readAllLines(Path.of(args[0]))) {
            if (line.isEmpty()) {
                continue;
            }
            String[] v = line.split(",");
            boxes.add(new Point(Long.parseLong(v[0]), Long.parseLong(v[1]), Long.parseLong(v[2])));
        }
        int n = boxes.size();
        List<Pair> pairs = new ArrayList<>(n * (n - 1) / 2);
        for (int i = 0; i < n; i++) {
            for (int j = i + 1; j < n; j++) {
                pairs.add(new Pair(boxes.get(i).distance(boxes.get(j)), i, j));
            }
        }
        pairs.sort(Comparator.comparingLong(Pair::dist).thenComparingInt(Pair::i).thenComparingInt(Pair::j));
        Circuits circuits = new Circuits(n);
        int part1 = 0;
        long part2 = 0;
        for (int k = 0; k < pairs.size(); k++) {
            if (k == n) {
                part1 = circuits.top3();
            }
            Pair p = pairs.get(k);
            if (circuits.union(p.i(), p.j()) && circuits.count == 1) {
                part2 = boxes.get(p.i()).x() * boxes.get(p.j()).x();
                break;
            }
        }
        System.out.println(part1 + " " + part2);
    }
}
