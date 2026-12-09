// render-table, fast: rows in flat int-array columns; one pass per query keeps
// the best k in a bounded max-heap of packed cost << 32 | id keys, adds into
// 16 per-category accumulators and sorts only the k kept keys at the end.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    static final long P = 1_000_003;

    static long state;

    static int below(int k) {
        state = state * 48_271 % 2_147_483_647L;
        return (int) (state % k);
    }

    /** Restores the max-heap order of heap[0 .. size) below the root. */
    static void siftDown(long[] heap, int size) {
        int i = 0;
        while (true) {
            int l = 2 * i + 1;
            if (l >= size) {
                return;
            }
            if (l + 1 < size && heap[l + 1] > heap[l]) {
                l++;
            }
            if (heap[l] <= heap[i]) {
                return;
            }
            long t = heap[i];
            heap[i] = heap[l];
            heap[l] = t;
            i = l;
        }
    }

    public static void main(String[] args) throws IOException {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        state = Long.parseLong(nums[0]);
        int n = Integer.parseInt(nums[1]);
        int queries = Integer.parseInt(nums[2]);
        int[] category = new int[n];
        int[] price = new int[n];
        int[] qty = new int[n];
        int[] day = new int[n];
        for (int i = 0; i < n; i++) {
            category[i] = below(16);
            price[i] = 1 + below(100_000);
            qty[i] = below(100);
            day[i] = below(365);
        }
        // Sort costs, smaller first: descending price, descending qty, ascending day.
        int[][] costs = {new int[n], new int[n], day};
        for (int i = 0; i < n; i++) {
            costs[0][i] = 100_000 - price[i];
            costs[1][i] = 99 - qty[i];
        }
        long[] heap = new long[64];
        long[] acc = new long[16];
        long a = 0;
        long b = 0;
        for (int q = 0; q < queries; q++) {
            int mask = 1 + below(65_535);
            int lo = below(365);
            int hi = lo + below(365 - lo);
            int k = 1 + below(50);
            int[] cost = costs[below(3)];
            Arrays.fill(acc, 0);
            int size = 0;
            for (int i = 0; i < n; i++) {
                int c = category[i];
                int d = day[i];
                if ((mask >> c & 1) == 0 || d < lo || d > hi) {
                    continue;
                }
                acc[c] += (long) price[i] * qty[i];
                long x = (long) cost[i] << 32 | i;
                if (size < k) {
                    int j = size++;
                    heap[j] = x;
                    while (j > 0 && heap[(j - 1) / 2] < x) {
                        heap[j] = heap[(j - 1) / 2];
                        j = (j - 1) / 2;
                    }
                    heap[j] = x;
                } else if (x < heap[0]) {
                    heap[0] = x;
                    siftDown(heap, size);
                }
            }
            Arrays.sort(heap, 0, size);
            for (int j = 0; j < size; j++) {
                a = (a + (j + 1L) * ((heap[j] & 0xffffffffL) + 1)) % P;
            }
            for (int c = 0; c < 16; c++) {
                b = (b + (c + 1L) * (acc[c] % P)) % P;
            }
        }
        System.out.println(a + " " + b);
    }
}
