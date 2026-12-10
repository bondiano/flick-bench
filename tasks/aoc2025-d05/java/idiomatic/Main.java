// aoc2025-d05, idiomatic: Range records sorted with List.sort, merged into
// disjoint ranges, and Collections.binarySearch per id.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;

public class Main {
    record Range(long start, long end) {}

    static final Comparator<Range> BY_START = Comparator.comparingLong(Range::start);

    /** Whether id lies in one of the merged ranges. */
    static boolean fresh(List<Range> merged, long id) {
        int i = Collections.binarySearch(merged, new Range(id, id), BY_START);
        // Not found: i is -(insertion point) - 1, and the candidate is just before it.
        int k = i >= 0 ? i : -i - 2;
        return k >= 0 && id <= merged.get(k).end();
    }

    public static void main(String[] args) throws IOException {
        String[] parts = Files.readString(Path.of(args[0])).split("\n\n");
        List<Range> ranges = new ArrayList<>();
        for (String line : parts[0].split("\n")) {
            int dash = line.indexOf('-');
            ranges.add(new Range(Long.parseLong(line.substring(0, dash)), Long.parseLong(line.substring(dash + 1))));
        }
        ranges.sort(BY_START);
        List<Range> merged = new ArrayList<>();
        for (Range r : ranges) {
            int last = merged.size() - 1;
            if (last >= 0 && r.start() <= merged.get(last).end()) {
                Range m = merged.get(last);
                merged.set(last, new Range(m.start(), Math.max(m.end(), r.end())));
            } else {
                merged.add(r);
            }
        }
        long fresh = parts[1].lines().mapToLong(Long::parseLong).filter(id -> fresh(merged, id)).count();
        long total = merged.stream().mapToLong(r -> r.end() - r.start() + 1).sum();
        System.out.println(fresh + " " + total);
    }
}
