// aoc2025-d09, fast: sorted coordinate arrays searched by bisection, the vertical
// edges sorted by column once, one flat array of prefix sums.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    /** The sorted distinct values c and c + 1 of the first n coordinates c. */
    static int[] compress(int[] coords, int n) {
        int[] all = new int[2 * n];
        for (int i = 0; i < n; i++) {
            all[2 * i] = coords[i];
            all[2 * i + 1] = coords[i] + 1;
        }
        Arrays.sort(all);
        int m = 0;
        for (int i = 0; i < all.length; i++) {
            if (m == 0 || all[i] != all[m - 1]) all[m++] = all[i];
        }
        return Arrays.copyOf(all, m);
    }

    /**
     * Sets row over the closed runs that the edges (packed as column * 2^20 + k,
     * sorted) crossing the line between rows t and t + 1 cut from it.
     */
    static void mark(boolean[] row, long[] edges, int[] lo, int[] hi, int t) {
        int start = -1;
        for (long e : edges) {
            int col = (int) (e >> 20), k = (int) (e & 0xFFFFF);
            if (lo[k] <= t && t < hi[k]) {
                if (start < 0) {
                    start = col;
                } else {
                    Arrays.fill(row, start, col + 1, true);
                    start = -1;
                }
            }
        }
    }

    public static void main(String[] args) throws IOException {
        byte[] data = Files.readAllBytes(Path.of(args[0]));
        int[] px = new int[data.length / 4 + 1], py = new int[data.length / 4 + 1];
        int n = 0, x = 0, v = 0;
        for (byte b : data) {
            if (b >= '0' && b <= '9') {
                v = v * 10 + (b - '0');
            } else if (b == ',') {
                x = v;
                v = 0;
            } else if (b == '\n') {
                px[n] = x;
                py[n++] = v;
                v = 0;
            }
        }
        int[] xs = compress(px, n), ys = compress(py, n);
        int[] lo = new int[n], hi = new int[n];
        long[] edges = new long[n];
        int m = 0;
        for (int i = 0; i < n; i++) {
            int j = (i + 1) % n;
            if (px[i] == px[j]) {
                lo[m] = Math.min(py[i], py[j]);
                hi[m] = Math.max(py[i], py[j]);
                edges[m] = ((long) Arrays.binarySearch(xs, px[i]) << 20) | m;
                m++;
            }
        }
        edges = Arrays.copyOf(edges, m);
        Arrays.sort(edges);

        // sums[j * stride + i]: the inside cells in rows ..j - 1 and columns ..i - 1.
        // A tile of row y is inside when it is in the closure of an inside run of
        // the line just above the row or of the line just below it.
        int w = xs.length, stride = w + 1;
        int[] sums = new int[(ys.length + 1) * stride];
        boolean[] row = new boolean[w];
        for (int j = 0; j < ys.length; j++) {
            Arrays.fill(row, false);
            mark(row, edges, lo, hi, ys[j]);
            mark(row, edges, lo, hi, ys[j] - 1);
            int prev = j * stride, base = prev + stride, acc = 0;
            for (int i = 0; i < w; i++) {
                if (row[i]) acc++;
                sums[base + i + 1] = sums[prev + i + 1] + acc;
            }
        }

        int[] cols = new int[n], rows = new int[n];
        for (int k = 0; k < n; k++) {
            cols[k] = Arrays.binarySearch(xs, px[k]);
            rows[k] = Arrays.binarySearch(ys, py[k]);
        }
        long part1 = 0, part2 = 0;
        for (int a = 0; a < n; a++) {
            int ax = px[a], ay = py[a], ac = cols[a], ar = rows[a];
            for (int b = a + 1; b < n; b++) {
                long area = (long) (Math.abs(ax - px[b]) + 1) * (Math.abs(ay - py[b]) + 1);
                if (area > part1) part1 = area;
                int bc = cols[b], br = rows[b];
                int c0 = Math.min(ac, bc), c1 = Math.max(ac, bc) + 1;
                int r0 = Math.min(ar, br), r1 = Math.max(ar, br) + 1;
                int l = r0 * stride, h = r1 * stride;
                int count = sums[h + c1] - sums[l + c1] - sums[h + c0] + sums[l + c0];
                if (count == (c1 - c0) * (r1 - r0) && area > part2) part2 = area;
            }
        }
        System.out.println(part1 + " " + part2);
    }
}
