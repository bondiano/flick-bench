// dist-crdt, fast: a replica keeps one sorted int[] per element whose
// entries are tag * 2 + removed (with a separate length), so a merge is one
// linear merge per element into a reused scratch array that is then swapped
// in, and a remove sets the flag bits.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    static final long P = 1_000_003;
    static final int[] EMPTY = new int[0];

    long state;

    int below(int k) {
        state = state * 48271 % 2147483647;
        return (int) (state % k);
    }

    static final class Replica {
        final int[] counter;
        final int[][] sets;
        final int[] lens;
        int seq;

        Replica(int n, int elements) {
            counter = new int[n];
            sets = new int[elements][];
            Arrays.fill(sets, EMPTY);
            lens = new int[elements];
        }
    }

    int[] scratch = new int[1024];

    void mergeSet(Replica r, int e, int[] b, int nb) {
        if (nb == 0) {
            return;
        }
        int[] a = r.sets[e];
        int na = r.lens[e];
        if (scratch.length < na + nb) {
            scratch = new int[2 * (na + nb)];
        }
        int[] out = scratch;
        int i = 0;
        int j = 0;
        int m = 0;
        while (i < na && j < nb) {
            int x = a[i];
            int y = b[j];
            if (x >> 1 < y >> 1) {
                out[m++] = x;
                i++;
            } else if (y >> 1 < x >> 1) {
                out[m++] = y;
                j++;
            } else {
                out[m++] = x | y;
                i++;
                j++;
            }
        }
        System.arraycopy(a, i, out, m, na - i);
        m += na - i;
        System.arraycopy(b, j, out, m, nb - j);
        m += nb - j;
        scratch = a;
        r.sets[e] = out;
        r.lens[e] = m;
    }

    void merge(Replica r, Replica q) {
        for (int i = 0; i < r.counter.length; i++) {
            r.counter[i] = Math.max(r.counter[i], q.counter[i]);
        }
        for (int e = 0; e < r.sets.length; e++) {
            mergeSet(r, e, q.sets[e], q.lens[e]);
        }
    }

    public static void main(String[] args) throws IOException {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        Main m = new Main();
        m.state = Long.parseLong(nums[0]);
        int n = Integer.parseInt(nums[1]);
        int ops = Integer.parseInt(nums[2]);
        int elements = Integer.parseInt(nums[3]);
        Replica[] replicas = new Replica[n];
        for (int i = 0; i < n; i++) {
            replicas[i] = new Replica(n, elements);
        }
        for (int s = 0; s < ops; s++) {
            int r = m.below(n);
            Replica rep = replicas[r];
            int k = m.below(10);
            if (k <= 3) {
                rep.counter[r] += 1 + m.below(5);
            } else if (k <= 6) {
                int e = m.below(elements);
                rep.seq++;
                int entry = (r << 20 | rep.seq) << 1;
                int len = rep.lens[e];
                int[] set = rep.sets[e];
                if (set.length == len) {
                    set = Arrays.copyOf(set, Math.max(4, 2 * len));
                    rep.sets[e] = set;
                }
                int at = Arrays.binarySearch(set, 0, len, entry);
                at = -at - 1;
                System.arraycopy(set, at, set, at + 1, len - at);
                set[at] = entry;
                rep.lens[e] = len + 1;
            } else if (k <= 8) {
                int e = m.below(elements);
                int[] set = rep.sets[e];
                for (int i = 0; i < rep.lens[e]; i++) {
                    set[i] |= 1;
                }
            } else {
                int q = m.below(n);
                if (q != r) {
                    m.merge(rep, replicas[q]);
                }
            }
        }
        Replica first = replicas[0];
        for (int q = 1; q < n; q++) {
            m.merge(first, replicas[q]);
        }
        long v = 0;
        for (int c : first.counter) {
            v += c;
        }
        long c = 0;
        long d = 0;
        for (int e = 0; e < elements; e++) {
            int live = 0;
            for (int i = 0; i < first.lens[e]; i++) {
                live += (first.sets[e][i] & 1) ^ 1;
            }
            if (live > 0) {
                c++;
                d = (d + (long) (e + 1) * live) % P;
            }
        }
        System.out.println((v % P) + " " + c + " " + d);
    }
}
