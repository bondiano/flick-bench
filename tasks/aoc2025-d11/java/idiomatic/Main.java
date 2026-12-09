// aoc2025-d11, idiomatic: hash maps from names to outputs, incoming counts
// and path counts; one topological order by Kahn's algorithm.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Deque;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class Main {
    static final int P = 1000003;

    public static void main(String[] args) throws IOException {
        Map<String, List<String>> outputs = new HashMap<>();
        Map<String, Integer> incoming = new HashMap<>();
        for (String line : Files.readAllLines(Path.of(args[0]))) {
            if (line.isEmpty()) {
                continue;
            }
            String[] parts = line.split(": ");
            List<String> outs = List.of(parts[1].split(" "));
            outputs.put(parts[0], outs);
            incoming.putIfAbsent(parts[0], 0);
            for (String o : outs) {
                incoming.merge(o, 1, Integer::sum);
            }
        }
        Deque<String> queue = new ArrayDeque<>();
        incoming.forEach((name, n) -> {
            if (n == 0) {
                queue.add(name);
            }
        });
        List<String> order = new ArrayList<>(incoming.size());
        while (!queue.isEmpty()) {
            String name = queue.poll();
            order.add(name);
            for (String o : outputs.getOrDefault(name, List.of())) {
                if (incoming.merge(o, -1, Integer::sum) == 0) {
                    queue.add(o);
                }
            }
        }
        // part 1: paths from you; part 2: paths from svr by visited set
        // (none, dac, fft, both)
        Map<String, Integer> paths = new HashMap<>(Map.of("you", 1));
        Map<String, int[]> states = new HashMap<>(Map.of("svr", new int[] {1, 0, 0, 0}));
        for (String name : order) {
            int here = paths.getOrDefault(name, 0);
            int[] from = states.getOrDefault(name, new int[4]);
            for (String o : outputs.getOrDefault(name, List.of())) {
                paths.put(o, (paths.getOrDefault(o, 0) + here) % P);
                int bit = switch (o) {
                    case "dac" -> 1;
                    case "fft" -> 2;
                    default -> 0;
                };
                int[] to = states.computeIfAbsent(o, k -> new int[4]);
                for (int seen = 0; seen < 4; seen++) {
                    to[seen | bit] = (to[seen | bit] + from[seen]) % P;
                }
            }
        }
        int[] out = states.getOrDefault("out", new int[4]);
        System.out.println(paths.getOrDefault("out", 0) + " " + out[3]);
    }
}
