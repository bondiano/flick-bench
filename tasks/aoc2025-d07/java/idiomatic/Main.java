// aoc2025-d07, idiomatic: a HashMap from beam column to its number of paths, one per row.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class Main {
    static final int P = 1_000_003;

    public static void main(String[] args) throws IOException {
        List<String> rows = Files.readAllLines(Path.of(args[0]));
        Map<Integer, Integer> beams = new HashMap<>();
        beams.put(rows.get(0).indexOf('S'), 1);
        int hit = 0;
        for (String row : rows.subList(1, rows.size())) {
            Map<Integer, Integer> next = new HashMap<>();
            for (Map.Entry<Integer, Integer> beam : beams.entrySet()) {
                int x = beam.getKey();
                int paths = beam.getValue();
                if (row.charAt(x) == '^') {
                    hit++;
                    next.merge(x - 1, paths, (a, b) -> (a + b) % P);
                    next.merge(x + 1, paths, (a, b) -> (a + b) % P);
                } else {
                    next.merge(x, paths, (a, b) -> (a + b) % P);
                }
            }
            beams = next;
        }
        int total = 0;
        for (int paths : beams.values()) {
            total = (total + paths) % P;
        }
        System.out.println(hit + " " + total);
    }
}
