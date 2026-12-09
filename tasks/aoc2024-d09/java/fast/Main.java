// aoc2024-d09, fast: two pointers over a flat block array for part 1; for
// part 2, nine hand-written binary min-heaps of gap starts over int arrays,
// heap k holding the gaps of length exactly k.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    // Heap k lives in heaps[k][0 .. sizes[k]).
    final int[][] heaps = new int[10][];
    final int[] sizes = new int[10];

    Main(int cap) {
        for (int k = 1; k <= 9; k++) {
            heaps[k] = new int[cap];
        }
    }

    void push(int k, int v) {
        int[] a = heaps[k];
        int j = sizes[k]++;
        while (j > 0) {
            int p = (j - 1) >> 1;
            if (a[p] <= v) {
                break;
            }
            a[j] = a[p];
            j = p;
        }
        a[j] = v;
    }

    /** Removes the smallest start of heap k, which is not empty. */
    void pop(int k) {
        int[] a = heaps[k];
        int n = --sizes[k];
        int v = a[n];
        int j = 0;
        while (true) {
            int c = 2 * j + 1;
            if (c >= n) {
                break;
            }
            if (c + 1 < n && a[c + 1] < a[c]) {
                c++;
            }
            if (a[c] >= v) {
                break;
            }
            a[j] = a[c];
            j = c;
        }
        a[j] = v;
    }

    public static void main(String[] args) throws IOException {
        byte[] text = Files.readAllBytes(Path.of(args[0]));
        int n = 0;
        while (n < text.length && text[n] >= '0' && text[n] <= '9') {
            n++;
        }
        int[] digits = new int[n];
        int[] starts = new int[n];
        int total = 0;
        for (int i = 0; i < n; i++) {
            digits[i] = text[i] - '0';
            starts[i] = total;
            total += digits[i];
        }

        // Part 1: blocks[p] is the file at p or -1; positions >= right are consumed.
        int[] blocks = new int[total];
        for (int i = 0; i < n; i++) {
            Arrays.fill(blocks, starts[i], starts[i] + digits[i], i % 2 == 0 ? i / 2 : -1);
        }
        long part1 = 0;
        int left = 0;
        int right = total;
        while (left < right) {
            int id = blocks[left];
            if (id >= 0) {
                part1 += (long) left * id;
            } else {
                right--;
                while (right > left && blocks[right] < 0) {
                    right--;
                }
                if (right == left) {
                    break;
                }
                part1 += (long) left * blocks[right];
            }
            left++;
        }

        // Part 2.
        Main m = new Main(n / 2 + 1);
        for (int i = 1; i < n; i += 2) {
            if (digits[i] > 0) {
                m.push(digits[i], starts[i]);
            }
        }
        long part2 = 0;
        for (int i = (n - 1) & ~1; i >= 0; i -= 2) {
            int len = digits[i];
            int start = starts[i];
            int best = start;
            int bestK = 0;
            for (int k = len; k <= 9; k++) {
                if (m.sizes[k] > 0 && m.heaps[k][0] < best) {
                    best = m.heaps[k][0];
                    bestK = k;
                }
            }
            if (bestK > 0) {
                m.pop(bestK);
                if (bestK > len) {
                    m.push(bestK - len, best + len);
                }
                start = best;
            }
            part2 += (long) (i / 2) * (len * start + len * (len - 1) / 2);
        }
        System.out.println(part1 + " " + part2);
    }
}
