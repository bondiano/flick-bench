// aoc2024-d23, idiomatic: a hash map from each name to the hash set of its
// neighbours' names; Bron–Kerbosch over hash sets.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

public class Main {
    static final Map<String, Set<String>> graph = new HashMap<>();

    /** The members of a that are also in b, walking the smaller set. */
    static Set<String> intersect(Set<String> a, Set<String> b) {
        if (a.size() > b.size()) {
            return intersect(b, a);
        }
        Set<String> out = new HashSet<>();
        for (String n : a) {
            if (b.contains(n)) {
                out.add(n);
            }
        }
        return out;
    }

    /** The number of members of a that are also in b. */
    static int common(Set<String> a, Set<String> b) {
        if (a.size() > b.size()) {
            return common(b, a);
        }
        int k = 0;
        for (String n : a) {
            if (b.contains(n)) {
                k++;
            }
        }
        return k;
    }

    /**
     * The larger of best and the largest maximal clique that extends r with
     * members of p and none of x.
     */
    static List<String> bronKerbosch(List<String> r, Set<String> p, Set<String> x, List<String> best) {
        if (p.isEmpty()) {
            return x.isEmpty() && r.size() > best.size() ? new ArrayList<>(r) : best;
        }
        String pivot = null;
        int most = -1;
        for (Set<String> s : List.of(p, x)) {
            for (String u : s) {
                int c = common(p, graph.get(u));
                if (c > most) {
                    pivot = u;
                    most = c;
                }
            }
        }
        List<String> candidates = new ArrayList<>(p);
        candidates.removeAll(graph.get(pivot));
        for (String v : candidates) {
            Set<String> near = graph.get(v);
            r.add(v);
            best = bronKerbosch(r, intersect(p, near), intersect(x, near), best);
            r.remove(r.size() - 1);
            p.remove(v);
            x.add(v);
        }
        return best;
    }

    static int code(String name) {
        return 26 * (name.charAt(0) - 'a') + (name.charAt(1) - 'a');
    }

    public static void main(String[] args) throws IOException {
        List<String[]> links = new ArrayList<>();
        for (String line : Files.readAllLines(Path.of(args[0]))) {
            if (line.isEmpty()) {
                continue;
            }
            String[] ab = line.split("-");
            graph.computeIfAbsent(ab[0], k -> new HashSet<>()).add(ab[1]);
            graph.computeIfAbsent(ab[1], k -> new HashSet<>()).add(ab[0]);
            links.add(ab[0].compareTo(ab[1]) < 0 ? ab : new String[] {ab[1], ab[0]});
        }
        int triangles = 0;
        for (String[] link : links) {
            String a = link[0], b = link[1];
            boolean t = a.startsWith("t") || b.startsWith("t");
            for (String c : intersect(graph.get(a), graph.get(b))) {
                if (c.compareTo(b) > 0 && (t || c.startsWith("t"))) {
                    triangles++;
                }
            }
        }
        List<String> best = bronKerbosch(new ArrayList<>(), new HashSet<>(graph.keySet()), new HashSet<>(), List.of());
        best = new ArrayList<>(best);
        Collections.sort(best);
        int checksum = 0;
        for (int i = 0; i < best.size(); i++) {
            checksum += (i + 1) * code(best.get(i));
        }
        System.out.println(triangles + " " + best.size() + " " + checksum);
    }
}
