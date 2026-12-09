// aoc2025-d07, fast: two flat arrays of path counts, swapped between rows.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

public class Main {
    static final int P = 1_000_003;

    /** a + b reduced into 1..P, for a in 0..P and b in 1..P. */
    static int add(int a, int b) {
        int s = a + b;
        return s > P ? s - P : s;
    }

    public static void main(String[] args) throws IOException {
        byte[] text = Files.readAllBytes(Path.of(args[0]));
        int width = 0;
        while (text[width] != '\n') {
            width++;
        }
        int height = text.length / (width + 1);
        // A count is kept in 1..P (P standing for 0), so 0 marks a column without a beam.
        int[] cur = new int[width];
        int[] next = new int[width];
        for (int x = 0; x < width; x++) {
            if (text[x] == 'S') {
                cur[x] = 1;
            }
        }
        int hit = 0;
        for (int y = 1; y < height; y++) {
            int base = y * (width + 1);
            for (int x = 0; x < width; x++) {
                int n = cur[x];
                if (n == 0) {
                    continue;
                }
                cur[x] = 0;
                if (text[base + x] == '^') {
                    hit++;
                    next[x - 1] = add(next[x - 1], n);
                    next[x + 1] = add(next[x + 1], n);
                } else {
                    next[x] = add(next[x], n);
                }
            }
            int[] t = cur;
            cur = next;
            next = t;
        }
        int total = 0;
        for (int n : cur) {
            total = (total + n) % P;
        }
        System.out.println(hit + " " + total);
    }
}
