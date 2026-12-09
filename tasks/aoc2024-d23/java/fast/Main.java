// aoc2024-d23, fast: names as codes 26*a + b (0..676), the neighbours of each
// code as a bit set of 11 longs in one flat array; Bron–Kerbosch over bit sets.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    static final int N = 676;
    static final int W = (N + 63) / 64;
    /** Names starting with t have codes T_FIRST .. T_FIRST + 25. */
    static final int T_FIRST = 26 * 19;

    static final long[] adj = new long[N * W];
    static int[] best = new int[0];

    static boolean isT(int c) {
        return c >= T_FIRST && c < T_FIRST + 26;
    }

    static boolean isEmpty(long[] s) {
        for (long word : s) {
            if (word != 0) {
                return false;
            }
        }
        return true;
    }

    /** The members of s that are neighbours of v. */
    static long[] near(long[] s, int v) {
        long[] out = new long[W];
        for (int k = 0; k < W; k++) {
            out[k] = s[k] & adj[v * W + k];
        }
        return out;
    }

    /**
     * Keeps in best the largest maximal clique that extends the first depth
     * codes of r with members of p and none of x.
     */
    static void bronKerbosch(int[] r, int depth, long[] p, long[] x) {
        if (isEmpty(p)) {
            if (isEmpty(x) && depth > best.length) {
                best = Arrays.copyOf(r, depth);
            }
            return;
        }
        int pivot = 0;
        int most = -1;
        for (int k = 0; k < W; k++) {
            for (long word = p[k] | x[k]; word != 0; word &= word - 1) {
                int u = k * 64 + Long.numberOfTrailingZeros(word);
                int c = 0;
                for (int j = 0; j < W; j++) {
                    c += Long.bitCount(p[j] & adj[u * W + j]);
                }
                if (c > most) {
                    pivot = u;
                    most = c;
                }
            }
        }
        for (int k = 0; k < W; k++) {
            for (long word = p[k] & ~adj[pivot * W + k]; word != 0; word &= word - 1) {
                int v = k * 64 + Long.numberOfTrailingZeros(word);
                r[depth] = v;
                bronKerbosch(r, depth + 1, near(p, v), near(x, v));
                p[k] &= ~(1L << v);
                x[k] |= 1L << v;
            }
        }
    }

    public static void main(String[] args) throws IOException {
        byte[] data = Files.readAllBytes(Path.of(args[0]));
        long[] everyone = new long[W];
        int count = data.length / 6;
        int[] la = new int[count];
        int[] lb = new int[count];
        for (int i = 0; i < count; i++) {
            int o = 6 * i;
            int a = 26 * (data[o] - 'a') + (data[o + 1] - 'a');
            int b = 26 * (data[o + 3] - 'a') + (data[o + 4] - 'a');
            adj[a * W + b / 64] |= 1L << b;
            adj[b * W + a / 64] |= 1L << a;
            everyone[a / 64] |= 1L << a;
            everyone[b / 64] |= 1L << b;
            la[i] = Math.min(a, b);
            lb[i] = Math.max(a, b);
        }
        int triangles = 0;
        for (int i = 0; i < count; i++) {
            int a = la[i], b = lb[i];
            boolean t = isT(a) || isT(b);
            for (int k = 0; k < W; k++) {
                for (long word = adj[a * W + k] & adj[b * W + k]; word != 0; word &= word - 1) {
                    int c = k * 64 + Long.numberOfTrailingZeros(word);
                    if (c > b && (t || isT(c))) {
                        triangles++;
                    }
                }
            }
        }
        bronKerbosch(new int[N + 1], 0, everyone, new long[W]);
        Arrays.sort(best);
        int checksum = 0;
        for (int i = 0; i < best.length; i++) {
            checksum += (i + 1) * best[i];
        }
        System.out.println(triangles + " " + best.length + " " + checksum);
    }
}
