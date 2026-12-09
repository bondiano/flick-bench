// aoc2024-d11, fast: two preallocated open-addressing tables swapped every
// blink, cleared through their list of used slots; digit counts by a table
// of powers of ten.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    static final int P = 1000003;
    static final int BITS = 14;
    static final int SIZE = 1 << BITS;
    static final long EMPTY = -1;
    static final long[] POW10 = new long[19];

    static {
        POW10[0] = 1;
        for (int i = 1; i < POW10.length; i++) {
            POW10[i] = POW10[i - 1] * 10;
        }
    }

    /** Stone value to count modulo P, with linear probing. */
    static final class Table {
        final long[] keys = new long[SIZE];
        final int[] counts = new int[SIZE];
        final int[] used = new int[SIZE / 2];
        int size;

        Table() {
            Arrays.fill(keys, EMPTY);
        }

        void add(long key, int count) {
            int i = (int) ((key * 0x9E3779B97F4A7C15L) >>> (64 - BITS));
            while (true) {
                long k = keys[i];
                if (k == key) {
                    int c = counts[i] + count;
                    counts[i] = c >= P ? c - P : c;
                    return;
                }
                if (k == EMPTY) {
                    if (size >= SIZE / 2) {
                        throw new IllegalStateException("table more than half full");
                    }
                    keys[i] = key;
                    counts[i] = count;
                    used[size++] = i;
                    return;
                }
                i = (i + 1) & (SIZE - 1);
            }
        }

        void clear() {
            for (int j = 0; j < size; j++) {
                keys[used[j]] = EMPTY;
            }
            size = 0;
        }

        int total() {
            int sum = 0;
            for (int j = 0; j < size; j++) {
                sum = (sum + counts[used[j]]) % P;
            }
            return sum;
        }
    }

    static void blink(Table from, Table to) {
        to.clear();
        for (int j = 0; j < from.size; j++) {
            int i = from.used[j];
            long n = from.keys[i];
            int count = from.counts[i];
            if (n == 0) {
                to.add(1, count);
                continue;
            }
            int digits = 1;
            while (digits < POW10.length && n >= POW10[digits]) {
                digits++;
            }
            if (digits % 2 == 0) {
                long div = POW10[digits / 2];
                to.add(n / div, count);
                to.add(n % div, count);
            } else {
                to.add(n * 2024, count);
            }
        }
    }

    public static void main(String[] args) throws IOException {
        String[] words = Files.readString(Path.of(args[0])).trim().split(" ");
        int blinks = Integer.parseInt(words[0]);
        Table cur = new Table();
        Table next = new Table();
        for (int i = 1; i < words.length; i++) {
            cur.add(Long.parseLong(words[i]), 1);
        }
        int part1 = 0;
        for (int i = 1; i <= blinks; i++) {
            blink(cur, next);
            Table t = cur;
            cur = next;
            next = t;
            if (i == 25) {
                part1 = cur.total();
            }
        }
        System.out.println(part1 + " " + cur.total());
    }
}
