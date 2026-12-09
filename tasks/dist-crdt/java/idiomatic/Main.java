// dist-crdt, idiomatic: a replica is a counter array and two HashMaps from
// element to a HashSet of tags; a merge unions them.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;

public class Main {
    static final long P = 1_000_003;

    long state;

    int below(int k) {
        state = state * 48271 % 2147483647;
        return (int) (state % k);
    }

    static final class Replica {
        final long[] counter;
        final Map<Integer, Set<Integer>> adds = new HashMap<>();
        final Map<Integer, Set<Integer>> removed = new HashMap<>();
        int seq;

        Replica(int n) {
            counter = new long[n];
        }

        static void union(Map<Integer, Set<Integer>> into, Map<Integer, Set<Integer>> from) {
            from.forEach((e, tags) -> into.computeIfAbsent(e, x -> new HashSet<>()).addAll(tags));
        }

        void merge(Replica other) {
            for (int i = 0; i < counter.length; i++) {
                counter[i] = Math.max(counter[i], other.counter[i]);
            }
            union(adds, other.adds);
            union(removed, other.removed);
        }

        int live(int e) {
            Set<Integer> gone = removed.getOrDefault(e, Set.of());
            return (int) adds.getOrDefault(e, Set.of()).stream().filter(t -> !gone.contains(t)).count();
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
            replicas[i] = new Replica(n);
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
                rep.adds.computeIfAbsent(e, x -> new HashSet<>()).add(r << 20 | rep.seq);
            } else if (k <= 8) {
                int e = m.below(elements);
                Set<Integer> tags = rep.adds.get(e);
                if (tags != null) {
                    rep.removed.computeIfAbsent(e, x -> new HashSet<>()).addAll(tags);
                }
            } else {
                int q = m.below(n);
                if (q != r) {
                    rep.merge(replicas[q]);
                }
            }
        }
        Replica first = replicas[0];
        for (int q = 1; q < n; q++) {
            first.merge(replicas[q]);
        }
        long v = 0;
        for (long c : first.counter) {
            v += c;
        }
        long c = 0;
        long d = 0;
        for (int e = 0; e < elements; e++) {
            int live = first.live(e);
            if (live > 0) {
                c++;
                d = (d + (long) (e + 1) * live) % P;
            }
        }
        System.out.println((v % P) + " " + c + " " + d);
    }
}
