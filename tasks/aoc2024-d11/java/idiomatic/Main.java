// aoc2024-d11, idiomatic: a HashMap from stone value to count, rebuilt every blink.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class Main {
    static final int P = 1000003;

    /** The stones that {@code n} becomes after one blink. */
    static List<Long> blinkOne(long n) {
        if (n == 0) {
            return List.of(1L);
        }
        String digits = Long.toString(n);
        if (digits.length() % 2 == 0) {
            int half = digits.length() / 2;
            return List.of(Long.parseLong(digits.substring(0, half)), Long.parseLong(digits.substring(half)));
        }
        return List.of(n * 2024);
    }

    static Map<Long, Integer> blink(Map<Long, Integer> stones) {
        Map<Long, Integer> next = new HashMap<>();
        stones.forEach((n, count) -> {
            for (long m : blinkOne(n)) {
                next.merge(m, count, (a, b) -> (a + b) % P);
            }
        });
        return next;
    }

    static int total(Map<Long, Integer> stones) {
        return stones.values().stream().reduce(0, (a, c) -> (a + c) % P);
    }

    public static void main(String[] args) throws IOException {
        String[] words = Files.readString(Path.of(args[0])).trim().split(" ");
        int blinks = Integer.parseInt(words[0]);
        Map<Long, Integer> stones = new HashMap<>();
        for (int i = 1; i < words.length; i++) {
            stones.merge(Long.parseLong(words[i]), 1, Integer::sum);
        }
        int part1 = 0;
        for (int i = 1; i <= blinks; i++) {
            stones = blink(stones);
            if (i == 25) {
                part1 = total(stones);
            }
        }
        System.out.println(part1 + " " + total(stones));
    }
}
