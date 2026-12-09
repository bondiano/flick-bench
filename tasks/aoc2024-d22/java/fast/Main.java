// aoc2024-d22, fast: flat arrays of 19^4 totals and buyer stamps, indexed by
// a rolling base-19 number of the last four changes.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

public class Main {
    static final int P = 1000003;
    static final int MASK = (1 << 24) - 1;
    static final int SEQS = 19 * 19 * 19 * 19;

    public static void main(String[] args) throws IOException {
        byte[] text = Files.readAllBytes(Path.of(args[0]));
        int[] totals = new int[SEQS];
        // stamp[k] == buyer marks sequence k as already offered by this buyer.
        int[] stamp = new int[SEQS];
        int buyer = 0;
        int sum = 0;
        int s = 0;
        int digits = 0;
        for (byte b : text) {
            if (b >= '0' && b <= '9') {
                s = s * 10 + (b - '0');
                digits++;
                continue;
            }
            if (b != '\n' || digits == 0) {
                continue;
            }
            buyer++;
            int price = s % 10;
            int key = 0;
            for (int i = 0; i < 2000; i++) {
                s = (s ^ (s << 6)) & MASK;
                s ^= s >> 5;
                s = (s ^ (s << 11)) & MASK;
                int q = s % 10;
                key = (key * 19 + q + 9 - price) % SEQS;
                price = q;
                if (i >= 3 && stamp[key] != buyer) {
                    stamp[key] = buyer;
                    totals[key] += q;
                }
            }
            sum = (sum + s) % P;
            s = 0;
            digits = 0;
        }
        int best = 0;
        for (int t : totals) {
            best = Math.max(best, t);
        }
        System.out.println(sum + " " + best);
    }
}
