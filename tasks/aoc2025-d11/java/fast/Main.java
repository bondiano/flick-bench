// aoc2025-d11, fast: names packed to 0..17575, outputs in compressed sparse
// rows, Kahn's queue and path counts in flat arrays.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    static final int P = 1000003;
    static final int CODES = 26 * 26 * 26;

    /** The code of the three-letter name at b[i..i + 3]. */
    static int code(byte[] b, int i) {
        return ((b[i] - 'a') * 26 + (b[i + 1] - 'a')) * 26 + (b[i + 2] - 'a');
    }

    static int name(String s) {
        return code(s.getBytes(), 0);
    }

    public static void main(String[] args) throws IOException {
        byte[] b = Files.readAllBytes(Path.of(args[0]));
        // first pass: out-degrees and in-degrees; a line is `abc: def ghi\n`
        int[] start = new int[CODES + 1];
        int[] indeg = new int[CODES];
        int[] sources = new int[b.length / 8 + 1];
        int lines = 0;
        for (int i = 0; i < b.length; i++) {
            int from = code(b, i);
            sources[lines++] = from;
            for (i += 4; b[i] == ' '; i += 4) {
                start[from + 1]++;
                indeg[code(b, i + 1)]++;
            }
        }
        for (int c = 0; c < CODES; c++) {
            start[c + 1] += start[c];
        }
        // second pass: targets, each line's in its own row
        int[] targets = new int[start[CODES]];
        int[] fill = Arrays.copyOf(start, CODES);
        for (int i = 0; i < b.length; i++) {
            int from = code(b, i);
            for (i += 4; b[i] == ' '; i += 4) {
                targets[fill[from]++] = code(b, i + 1);
            }
        }
        // Kahn: every device with a line or as a target; out has no line but is a target
        int[] order = new int[lines + 1];
        int tail = 0;
        for (int k = 0; k < lines; k++) {
            if (indeg[sources[k]] == 0) {
                order[tail++] = sources[k];
            }
        }
        for (int head = 0; head < tail; head++) {
            int u = order[head];
            for (int i = start[u]; i < start[u + 1]; i++) {
                int v = targets[i];
                if (--indeg[v] == 0) {
                    order[tail++] = v;
                }
            }
        }
        int dac = name("dac");
        int fft = name("fft");
        int[] paths = new int[CODES];
        int[] states = new int[CODES * 4];
        paths[name("you")] = 1;
        states[name("svr") * 4] = 1;
        for (int k = 0; k < tail; k++) {
            int u = order[k];
            int here = paths[u];
            for (int i = start[u]; i < start[u + 1]; i++) {
                int v = targets[i];
                paths[v] = (paths[v] + here) % P;
                int bit = v == dac ? 1 : v == fft ? 2 : 0;
                for (int seen = 0; seen < 4; seen++) {
                    int slot = v * 4 + (seen | bit);
                    states[slot] = (states[slot] + states[u * 4 + seen]) % P;
                }
            }
        }
        int out = name("out");
        System.out.println(paths[out] + " " + states[out * 4 + 3]);
    }
}
