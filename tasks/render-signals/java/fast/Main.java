// render-signals, fast: forward and reverse edges in flat CSR int arrays, a
// hand-written binary min-heap of ids, and per-batch stamps for "written"
// and "queued" instead of clearing.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    static final int P = 1000003;

    static long state;
    static int sources;
    static int[] values;
    static int[] start;
    static int[] dep;
    static byte[] op;
    static int[] revStart;
    static int[] rev;
    static int[] queued;
    static int[] heap;
    static int size;
    static int recomputed;
    static int h;

    static int below(int k) {
        state = state * 48271 % 2147483647L;
        return (int) (state % k);
    }

    static int eval(int i) {
        int j = i - sources;
        int lo = start[j];
        int hi = start[j + 1];
        switch (op[j]) {
            case 0: {
                int sum = 0;
                for (int e = lo; e < hi; e++) {
                    sum += values[dep[e]];
                }
                return sum % 1000;
            }
            case 1: {
                int best = 0;
                for (int e = lo; e < hi; e++) {
                    best = Math.max(best, values[dep[e]]);
                }
                return best;
            }
            default:
                return (3 * values[dep[lo]] + values[dep[hi - 1]]) % 1000;
        }
    }

    static void changed(int i, int b) {
        h = (h + (i + 1) * (values[i] + 1)) % P;
        for (int e = revStart[i]; e < revStart[i + 1]; e++) {
            int d = rev[e];
            if (queued[d] != b) {
                queued[d] = b;
                push(d);
            }
        }
    }

    static void push(int x) {
        int i = size++;
        while (i > 0) {
            int up = (i - 1) >> 1;
            if (heap[up] <= x) {
                break;
            }
            heap[i] = heap[up];
            i = up;
        }
        heap[i] = x;
    }

    static int pop() {
        int top = heap[0];
        int last = heap[--size];
        int i = 0;
        while (true) {
            int c = 2 * i + 1;
            if (c >= size) {
                break;
            }
            if (c + 1 < size && heap[c + 1] < heap[c]) {
                c++;
            }
            if (heap[c] >= last) {
                break;
            }
            heap[i] = heap[c];
            i = c;
        }
        heap[i] = last;
        return top;
    }

    public static void main(String[] args) throws IOException {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        state = Long.parseLong(nums[0]);
        int n = Integer.parseInt(nums[1]);
        int batches = Integer.parseInt(nums[2]);
        int batch = Integer.parseInt(nums[3]);
        sources = n / 8;
        int m = n - sources;
        values = new int[n];
        for (int i = 0; i < sources; i++) {
            values[i] = below(1000);
        }
        // Derived signal j (id sources + j) reads dep[start[j] .. start[j + 1]).
        start = new int[m + 1];
        dep = new int[3 * m];
        op = new byte[m];
        revStart = new int[n + 1];
        int edges = 0;
        for (int i = sources; i < n; i++) {
            int k = 1 + below(3);
            for (int t = 0; t < k; t++) {
                int d = below(i);
                dep[edges++] = d;
                revStart[d + 1]++;
            }
            start[i - sources + 1] = edges;
            op[i - sources] = (byte) below(3);
        }
        for (int i = sources; i < n; i++) {
            values[i] = eval(i);
        }
        for (int i = 0; i < n; i++) {
            revStart[i + 1] += revStart[i];
        }
        // Dependents of i: rev[revStart[i] .. revStart[i + 1]).
        int[] fill = Arrays.copyOf(revStart, n);
        rev = new int[edges];
        for (int j = 0; j < m; j++) {
            for (int e = start[j]; e < start[j + 1]; e++) {
                rev[fill[dep[e]]++] = sources + j;
            }
        }

        int[] written = new int[sources];
        int[] before = new int[sources];
        int[] touched = new int[batch];
        queued = new int[n];
        heap = new int[n];
        for (int b = 1; b <= batches; b++) {
            int count = 0;
            for (int w = 0; w < batch; w++) {
                int s = below(sources);
                if (written[s] != b) {
                    written[s] = b;
                    before[s] = values[s];
                    touched[count++] = s;
                }
                values[s] = below(1000);
            }
            for (int t = 0; t < count; t++) {
                int s = touched[t];
                if (values[s] != before[s]) {
                    changed(s, b);
                }
            }
            while (size > 0) {
                int i = pop();
                recomputed++;
                int v = eval(i);
                if (v != values[i]) {
                    values[i] = v;
                    changed(i, b);
                }
            }
        }
        int f = 0;
        for (int i = 0; i < n; i++) {
            f = (f + (i + 1) * values[i]) % P;
        }
        System.out.println(recomputed + " " + h + " " + f);
    }
}
