// render-signals, idiomatic: signal records with dependency lists, a list of
// dependent lists, a HashMap of each batch's writes, a HashSet of queued ids
// and a PriorityQueue of ids.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.PriorityQueue;
import java.util.Set;

public class Main {
    static final int P = 1000003;

    static long state;

    static int below(int k) {
        state = state * 48271 % 2147483647L;
        return (int) (state % k);
    }

    record Derived(List<Integer> deps, int op) {
        int eval(List<Integer> values) {
            return switch (op) {
                case 0 -> deps.stream().mapToInt(values::get).sum() % 1000;
                case 1 -> deps.stream().mapToInt(values::get).max().orElse(0);
                default -> (3 * values.get(deps.get(0)) + values.get(deps.get(deps.size() - 1))) % 1000;
            };
        }
    }

    static final class Propagation {
        final List<Integer> values;
        final List<Derived> derived;
        final List<List<Integer>> dependents;
        final PriorityQueue<Integer> queue = new PriorityQueue<>();
        final Set<Integer> queued = new HashSet<>();
        int recomputed;
        long h;

        Propagation(List<Integer> values, List<Derived> derived, List<List<Integer>> dependents) {
            this.values = values;
            this.derived = derived;
            this.dependents = dependents;
        }

        void changed(int i) {
            h = (h + (long) (i + 1) * (values.get(i) + 1)) % P;
            for (int d : dependents.get(i)) {
                if (queued.add(d)) {
                    queue.add(d);
                }
            }
        }

        void batch(Map<Integer, Integer> writes, int sources) {
            queued.clear();
            writes.forEach((s, v) -> {
                if (!values.get(s).equals(v)) {
                    values.set(s, v);
                    changed(s);
                }
            });
            for (Integer i = queue.poll(); i != null; i = queue.poll()) {
                recomputed++;
                int v = derived.get(i - sources).eval(values);
                if (v != values.get(i)) {
                    values.set(i, v);
                    changed(i);
                }
            }
        }
    }

    public static void main(String[] args) throws IOException {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        state = Long.parseLong(nums[0]);
        int n = Integer.parseInt(nums[1]);
        int batches = Integer.parseInt(nums[2]);
        int batch = Integer.parseInt(nums[3]);
        int sources = n / 8;
        List<Integer> values = new ArrayList<>(n);
        for (int i = 0; i < sources; i++) {
            values.add(below(1000));
        }
        List<Derived> derived = new ArrayList<>(n - sources);
        for (int i = sources; i < n; i++) {
            int k = 1 + below(3);
            List<Integer> deps = new ArrayList<>(k);
            for (int j = 0; j < k; j++) {
                deps.add(below(i));
            }
            derived.add(new Derived(deps, below(3)));
        }
        List<List<Integer>> dependents = new ArrayList<>(n);
        for (int i = 0; i < n; i++) {
            dependents.add(new ArrayList<>());
        }
        for (int j = 0; j < derived.size(); j++) {
            Derived d = derived.get(j);
            values.add(d.eval(values));
            for (int dep : d.deps()) {
                dependents.get(dep).add(sources + j);
            }
        }

        Propagation run = new Propagation(values, derived, dependents);
        for (int b = 0; b < batches; b++) {
            Map<Integer, Integer> writes = new HashMap<>();
            for (int w = 0; w < batch; w++) {
                int s = below(sources);
                writes.put(s, below(1000));
            }
            run.batch(writes, sources);
        }
        long f = 0;
        for (int i = 0; i < n; i++) {
            f = (f + (long) (i + 1) * values.get(i)) % P;
        }
        System.out.println(run.recomputed + " " + run.h + " " + f);
    }
}
