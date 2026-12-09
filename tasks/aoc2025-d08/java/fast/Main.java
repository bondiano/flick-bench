// aoc2025-d08, fast: every pair packed into one long key (distance << 22 |
// i << 11 | j) in a flat array sorted in place; flat parent and size arrays.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    static final int BITS = 11;
    static final long MASK = (1L << BITS) - 1;

    static int find(int[] parent, int i) {
        int root = i;
        while (parent[root] != root) {
            root = parent[root];
        }
        while (parent[i] != root) {
            int next = parent[i];
            parent[i] = root;
            i = next;
        }
        return root;
    }

    public static void main(String[] args) throws IOException {
        byte[] text = Files.readAllBytes(Path.of(args[0]));
        long[] coords = new long[text.length / 2];
        int len = 0;
        long v = 0;
        for (byte b : text) {
            if (b >= '0' && b <= '9') {
                v = v * 10 + (b - '0');
            } else {
                coords[len++] = v;
                v = 0;
            }
        }
        int n = len / 3;
        if (n > 1 << BITS) {
            throw new IllegalArgumentException("at most 2048 boxes");
        }
        long[] keys = new long[n * (n - 1) / 2];
        int m = 0;
        for (int i = 0; i < n; i++) {
            long x = coords[3 * i], y = coords[3 * i + 1], z = coords[3 * i + 2];
            for (int j = i + 1; j < n; j++) {
                long dx = x - coords[3 * j], dy = y - coords[3 * j + 1], dz = z - coords[3 * j + 2];
                keys[m++] = (dx * dx + dy * dy + dz * dz) << (2 * BITS) | (long) i << BITS | j;
            }
        }
        Arrays.sort(keys);
        int[] parent = new int[n];
        int[] size = new int[n];
        for (int i = 0; i < n; i++) {
            parent[i] = i;
            size[i] = 1;
        }
        int circuits = n;
        int part1 = 0;
        long part2 = 0;
        for (int k = 0; k < m; k++) {
            if (k == n) {
                int t1 = 0, t2 = 0, t3 = 0;
                for (int r = 0; r < n; r++) {
                    if (parent[r] != r) {
                        continue;
                    }
                    int s = size[r];
                    if (s > t1) {
                        t3 = t2;
                        t2 = t1;
                        t1 = s;
                    } else if (s > t2) {
                        t3 = t2;
                        t2 = s;
                    } else if (s > t3) {
                        t3 = s;
                    }
                }
                part1 = t1 * t2 * t3;
            }
            int i = (int) (keys[k] >> BITS & MASK), j = (int) (keys[k] & MASK);
            int a = find(parent, i), b = find(parent, j);
            if (a == b) {
                continue;
            }
            if (size[a] < size[b]) {
                int t = a;
                a = b;
                b = t;
            }
            parent[b] = a;
            size[a] += size[b];
            if (--circuits == 1) {
                part2 = coords[3 * i] * coords[3 * j];
                break;
            }
        }
        System.out.println(part1 + " " + part2);
    }
}
