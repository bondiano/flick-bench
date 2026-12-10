// aoc2025-d05, fast: starts and ends in two long arrays, each sorted in place;
// a sweep writes the merged ranges over their fronts; ids are parsed from the
// bytes and binary-searched without allocation.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    public static void main(String[] args) throws IOException {
        byte[] text = Files.readAllBytes(Path.of(args[0]));
        int split = 0;
        while (text[split] != '\n' || text[split + 1] != '\n') {
            split++;
        }
        int count = 0;
        for (int i = 0; i <= split; i++) {
            if (text[i] == '\n') {
                count++;
            }
        }
        long[] starts = new long[count];
        long[] ends = new long[count];
        long n = 0;
        for (int i = 0, k = 0; i <= split; i++) {
            byte b = text[i];
            if (b == '-') {
                starts[k] = n;
                n = 0;
            } else if (b == '\n') {
                ends[k++] = n;
                n = 0;
            } else {
                n = n * 10 + (b - '0');
            }
        }
        Arrays.sort(starts);
        Arrays.sort(ends);
        // The k-th smallest start never exceeds the k-th smallest end, so a
        // merged range ends at end k - 1 exactly when start k lies past it.
        int m = 0;
        for (int k = 1; k < count; k++) {
            if (starts[k] > ends[k - 1]) {
                ends[m] = ends[k - 1];
                starts[++m] = starts[k];
            }
        }
        ends[m++] = ends[count - 1];
        int fresh = 0;
        long id = 0;
        for (int i = split + 2; i < text.length; i++) {
            byte b = text[i];
            if (b != '\n') {
                id = id * 10 + (b - '0');
                continue;
            }
            // lo becomes the number of merged ranges starting at or before id.
            int lo = 0;
            int hi = m;
            while (lo < hi) {
                int mid = (lo + hi) >>> 1;
                if (starts[mid] <= id) {
                    lo = mid + 1;
                } else {
                    hi = mid;
                }
            }
            if (lo > 0 && id <= ends[lo - 1]) {
                fresh++;
            }
            id = 0;
        }
        long total = 0;
        for (int i = 0; i < m; i++) {
            total += ends[i] - starts[i] + 1;
        }
        System.out.println(fresh + " " + total);
    }
}
