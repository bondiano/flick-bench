// aoc2024-d09, idiomatic: a block list with two pointers for part 1; file and
// gap span lists with a linear search for part 2, empty gaps removed.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class Main {
    static final int FREE = -1;

    record Span(int start, int len) {}

    /** The checksum after moving single blocks. */
    static long compactBlocks(int[] digits) {
        List<Integer> blocks = new ArrayList<>();
        for (int i = 0; i < digits.length; i++) {
            blocks.addAll(Collections.nCopies(digits[i], i % 2 == 0 ? i / 2 : FREE));
        }
        int left = 0;
        int right = blocks.size() - 1;
        while (true) {
            while (left < right && blocks.get(left) != FREE) {
                left++;
            }
            while (left < right && blocks.get(right) == FREE) {
                right--;
            }
            if (left >= right) {
                break;
            }
            Collections.swap(blocks, left, right);
        }
        long sum = 0;
        for (int p = 0; p < blocks.size(); p++) {
            int id = blocks.get(p);
            if (id != FREE) {
                sum += (long) p * id;
            }
        }
        return sum;
    }

    /** The checksum after moving whole files. */
    static long compactFiles(int[] digits) {
        List<Span> files = new ArrayList<>();
        List<Span> gaps = new ArrayList<>();
        int pos = 0;
        for (int i = 0; i < digits.length; i++) {
            if (i % 2 == 0) {
                files.add(new Span(pos, digits[i]));
            } else if (digits[i] > 0) {
                gaps.add(new Span(pos, digits[i]));
            }
            pos += digits[i];
        }
        for (int f = files.size() - 1; f >= 0; f--) {
            Span file = files.get(f);
            for (int j = 0; j < gaps.size() && gaps.get(j).start() < file.start(); j++) {
                Span gap = gaps.get(j);
                if (gap.len() >= file.len()) {
                    files.set(f, new Span(gap.start(), file.len()));
                    if (gap.len() == file.len()) {
                        gaps.remove(j);
                    } else {
                        gaps.set(j, new Span(gap.start() + file.len(), gap.len() - file.len()));
                    }
                    break;
                }
            }
        }
        long sum = 0;
        for (int id = 0; id < files.size(); id++) {
            Span file = files.get(id);
            for (int p = file.start(); p < file.start() + file.len(); p++) {
                sum += (long) id * p;
            }
        }
        return sum;
    }

    public static void main(String[] args) throws IOException {
        int[] digits = Files.readString(Path.of(args[0])).trim().chars().map(c -> c - '0').toArray();
        System.out.println(compactBlocks(digits) + " " + compactFiles(digits));
    }
}
