// dist-raft, fast: node fields in parallel arrays, all logs in one flat
// array of packed entries (ticks slots per node) with explicit lengths;
// replication copies only the suffix after the common prefix.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

public class Main {
    static final long P = 1000003;

    public static void main(String[] args) throws IOException {
        String[] words = Files.readString(Path.of(args[0])).trim().split("\\s+");
        long state = Long.parseLong(words[0]);
        int n = Integer.parseInt(words[1]);
        int ticks = Integer.parseInt(words[2]);
        int rate = Integer.parseInt(words[3]);
        int cap = ticks;
        int[] term = new int[n];
        boolean[] lead = new boolean[n];
        int[] side = new int[n];
        int[] len = new int[n];
        int[] commit = new int[n];
        // an entry is term << 32 | value
        long[] log = new long[n * cap];
        lead[0] = true;
        long truncated = 0;
        for (int t = 0; t < ticks; t++) {
            state = state * 48271 % 2147483647;
            if (state % rate == 0) {
                for (int i = 0; i < n; i++) {
                    state = state * 48271 % 2147483647;
                    side[i] = (int) (state % 2);
                }
            }
            int ones = 0;
            for (int i = 0; i < n; i++) {
                ones += side[i];
            }
            int maj = ones > n / 2 ? 1 : 0;

            int high = 0;
            int top = 0;
            boolean has = false;
            for (int i = 0; i < n; i++) {
                top = Math.max(top, term[i]);
                if (side[i] == maj) {
                    high = Math.max(high, term[i]);
                }
            }
            for (int i = 0; i < n; i++) {
                if (side[i] == maj && lead[i] && term[i] == high) {
                    has = true;
                    break;
                }
            }
            if (!has) {
                int cand = -1;
                int bestLast = 0;
                int bestLen = 0;
                for (int i = 0; i < n; i++) {
                    if (side[i] != maj) {
                        continue;
                    }
                    int last = len[i] > 0 ? (int) (log[i * cap + len[i] - 1] >>> 32) : 0;
                    if (cand < 0 || last > bestLast || (last == bestLast && len[i] > bestLen)) {
                        cand = i;
                        bestLast = last;
                        bestLen = len[i];
                    }
                    term[i] = top + 1;
                    lead[i] = false;
                }
                lead[cand] = true;
            }

            for (int i = 0; i < n; i++) {
                if (lead[i]) {
                    state = state * 48271 % 2147483647;
                    log[i * cap + len[i]] = (long) term[i] << 32 | state % 1000000;
                    len[i]++;
                }
            }

            for (int i = 0; i < n; i++) {
                if (!lead[i]) {
                    continue;
                }
                int bi = i * cap;
                int li = len[i];
                for (int j = 0; j < n; j++) {
                    if (j == i || side[j] != side[i]) {
                        continue;
                    }
                    if (term[j] > term[i]) {
                        lead[i] = false;
                        break;
                    }
                    term[j] = term[i];
                    lead[j] = false;
                    int bj = j * cap;
                    int lj = len[j];
                    int p = Math.min(li, lj);
                    while (p > 0 && log[bi + p - 1] >>> 32 != log[bj + p - 1] >>> 32) {
                        p--;
                    }
                    truncated += lj - p;
                    System.arraycopy(log, bi + p, log, bj + p, li - p);
                    len[j] = li;
                }
            }

            for (int i = 0; i < n; i++) {
                int l = len[i];
                if (lead[i] && side[i] == maj && l > 0 && (int) (log[i * cap + l - 1] >>> 32) == term[i]) {
                    for (int j = 0; j < n; j++) {
                        if (side[j] == maj) {
                            commit[j] = l;
                        }
                    }
                }
            }
        }
        int c = 0;
        int lo = 0;
        for (int i = 0; i < n; i++) {
            if (commit[i] > c) {
                c = commit[i];
                lo = i;
            }
        }
        long d = 0;
        for (int k = 0; k < c; k++) {
            d = (d + (k + 1L) * (log[lo * cap + k] & 0xffffffffL)) % P;
        }
        System.out.println(c + " " + d + " " + truncated);
    }
}
