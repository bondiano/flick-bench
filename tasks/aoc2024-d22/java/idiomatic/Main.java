// aoc2024-d22, idiomatic: a hash map of totals keyed by a record of the four
// changes and a hash set of the sequences each buyer has already offered.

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
    static final int P = 1000003;
    static final int MASK = (1 << 24) - 1;

    record Changes(int a, int b, int c, int d) {}

    static int next(int s) {
        s = (s ^ (s << 6)) & MASK;
        s = (s ^ (s >> 5)) & MASK;
        return (s ^ (s << 11)) & MASK;
    }

    public static void main(String[] args) throws IOException {
        int sum = 0;
        Map<Changes, Integer> totals = new HashMap<>();
        for (String line : Files.readAllLines(Path.of(args[0]))) {
            int s = Integer.parseInt(line.trim());
            List<Integer> prices = new ArrayList<>();
            prices.add(s % 10);
            for (int i = 0; i < 2000; i++) {
                s = next(s);
                prices.add(s % 10);
            }
            sum = (sum + s) % P;
            List<Integer> changes = new ArrayList<>();
            for (int i = 1; i < prices.size(); i++) {
                changes.add(prices.get(i) - prices.get(i - 1));
            }
            Set<Changes> seen = new HashSet<>();
            for (int i = 4; i < prices.size(); i++) {
                Changes key = new Changes(
                        changes.get(i - 4), changes.get(i - 3), changes.get(i - 2), changes.get(i - 1));
                if (seen.add(key)) {
                    totals.merge(key, prices.get(i), Integer::sum);
                }
            }
        }
        int best = totals.isEmpty() ? 0 : Collections.max(totals.values());
        System.out.println(sum + " " + best);
    }
}
