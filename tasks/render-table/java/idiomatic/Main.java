// render-table, idiomatic: a list of row records; per query a stream filter, a
// full sort of the selected rows with a comparator, the first k, and a
// groupingBy collector into a map from category to its sum.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

public class Main {
    static final long P = 1_000_003;

    record Row(int id, int category, int price, int qty, int day) {}

    static long state;

    static int below(int k) {
        state = state * 48_271 % 2_147_483_647L;
        return (int) (state % k);
    }

    static final List<Comparator<Row>> ORDERS = List.of(
            Comparator.comparingInt(Row::price).reversed().thenComparingInt(Row::id),
            Comparator.comparingInt(Row::qty).reversed().thenComparingInt(Row::id),
            Comparator.comparingInt(Row::day).thenComparingInt(Row::id));

    public static void main(String[] args) throws IOException {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        state = Long.parseLong(nums[0]);
        int n = Integer.parseInt(nums[1]);
        int queries = Integer.parseInt(nums[2]);
        List<Row> rows = new ArrayList<>(n);
        for (int id = 0; id < n; id++) {
            int category = below(16);
            int price = 1 + below(100_000);
            int qty = below(100);
            int day = below(365);
            rows.add(new Row(id, category, price, qty, day));
        }
        long a = 0;
        long b = 0;
        for (int q = 0; q < queries; q++) {
            int mask = 1 + below(65_535);
            int lo = below(365);
            int hi = lo + below(365 - lo);
            int k = 1 + below(50);
            int key = below(3);
            List<Row> selected = rows.stream()
                    .filter(r -> (mask >> r.category() & 1) == 1 && r.day() >= lo && r.day() <= hi)
                    .toList();
            List<Row> page = selected.stream().sorted(ORDERS.get(key)).limit(k).toList();
            for (int j = 0; j < page.size(); j++) {
                a = (a + (j + 1L) * (page.get(j).id() + 1)) % P;
            }
            Map<Integer, Long> sums = selected.stream()
                    .collect(Collectors.groupingBy(
                            Row::category, Collectors.summingLong(r -> (long) r.price() * r.qty())));
            for (Map.Entry<Integer, Long> e : sums.entrySet()) {
                b = (b + (e.getKey() + 1) * (e.getValue() % P)) % P;
            }
        }
        System.out.println(a + " " + b);
    }
}
