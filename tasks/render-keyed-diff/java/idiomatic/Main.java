// render-keyed-diff, idiomatic: immutable row records in an ArrayList, a HashMap
// from id to old index, patience-sorting LIS.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

public class Main {
    static final String[] ADJ = {
        "quick", "silent", "brave", "tiny", "bright", "calm", "eager", "fancy", "gentle", "happy",
        "jolly", "kind", "lively", "merry", "nimble", "odd", "proud", "quiet", "rapid", "witty",
    };
    static final String[] COLOUR = {
        "red", "amber", "green", "teal", "blue", "indigo", "violet", "white", "black", "grey",
    };
    static final String[] NOUN = {
        "table", "lamp", "river", "cloud", "piano", "garden", "rocket", "pencil", "window", "bridge",
        "candle", "harbor",
    };
    static final long P = 1_000_003;

    record Row(long id, String label) {}

    static final class Model {
        long state;
        long nextId = 1;

        Model(long seed) {
            state = seed;
        }

        int below(int k) {
            state = state * 48_271 % 2_147_483_647L;
            return (int) (state % k);
        }

        Row newRow() {
            int a = below(20);
            int c = below(10);
            int n = below(12);
            return new Row(nextId++, ADJ[a] + " " + COLOUR[c] + " " + NOUN[n]);
        }
    }

    static final class Totals {
        long inserted;
        long removed;
        long updated;
        long moved;
    }

    static int lis(List<Integer> seq) {
        List<Integer> tails = new ArrayList<>();
        for (int v : seq) {
            int pos = Collections.binarySearch(tails, v);
            if (pos < 0) {
                pos = -pos - 1;
            }
            if (pos == tails.size()) {
                tails.add(v);
            } else {
                tails.set(pos, v);
            }
        }
        return tails.size();
    }

    static void diff(List<Row> old, List<Row> now, Totals totals) {
        Map<Long, Integer> oldIndex = new HashMap<>();
        for (int i = 0; i < old.size(); i++) {
            oldIndex.put(old.get(i).id(), i);
        }
        Set<Long> newIds = new HashSet<>();
        for (Row row : now) {
            newIds.add(row.id());
        }
        for (Row row : old) {
            if (!newIds.contains(row.id())) {
                totals.removed++;
            }
        }
        List<Integer> kept = new ArrayList<>();
        for (Row row : now) {
            Integer i = oldIndex.get(row.id());
            if (i == null) {
                totals.inserted++;
            } else {
                if (!old.get(i).label().equals(row.label())) {
                    totals.updated++;
                }
                kept.add(i);
            }
        }
        totals.moved += kept.size() - lis(kept);
    }

    public static void main(String[] args) throws IOException {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        long seed = Long.parseLong(nums[0]);
        int n = Integer.parseInt(nums[1]);
        int rounds = Integer.parseInt(nums[2]);
        Model model = new Model(seed);
        List<Row> list = new ArrayList<>();
        Totals totals = new Totals();
        for (int round = 0; round < rounds; round++) {
            for (int k = 0; k < 8; k++) {
                List<Row> old = new ArrayList<>(list);
                switch (k) {
                    case 0 -> {
                        list = new ArrayList<>();
                        for (int i = 0; i < n; i++) {
                            list.add(model.newRow());
                        }
                    }
                    case 1 -> {
                        for (int i = 0; i < list.size(); i += 10) {
                            Row row = list.get(i);
                            list.set(i, new Row(row.id(), row.label() + " !!!"));
                        }
                    }
                    case 2 -> {
                        if (list.size() >= 4) {
                            Collections.swap(list, 1, list.size() - 2);
                        }
                    }
                    case 3 -> {
                        if (!list.isEmpty()) {
                            list.remove(model.below(list.size()));
                        }
                    }
                    case 4 -> {
                        for (int i = 0; i < n; i++) {
                            list.add(model.newRow());
                        }
                    }
                    case 5 -> list.sort(Comparator.comparing(Row::label));
                    case 6 -> {
                        list.removeIf(row -> row.id() % 3 == 0);
                        for (int j = 0; j < 10; j++) {
                            int i = model.below(list.size() + 1);
                            list.add(i, model.newRow());
                        }
                    }
                    default -> {
                        if (list.size() > 2 * n) {
                            list = new ArrayList<>(list.subList(list.size() - n, list.size()));
                        }
                    }
                }
                diff(old, list, totals);
            }
        }
        long h = 0;
        for (Row row : list) {
            h = (h * 31 + row.id() % P) % P;
            for (int j = 0; j < row.label().length(); j++) {
                h = (h * 31 + row.label().charAt(j)) % P;
            }
        }
        System.out.println(
                totals.inserted + " " + totals.removed + " " + totals.updated + " " + totals.moved + " " + h);
    }
}
