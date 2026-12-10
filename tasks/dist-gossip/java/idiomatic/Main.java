// dist-gossip, idiomatic: each node's knowledge is a HashSet of rumor ids; the
// deliveries of a round collect in a HashMap from node to set and are merged
// once the round's sends are done.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

public class Main {
    long state;

    int below(int k) {
        state = state * 48271 % 2147483647;
        return (int) (state % k);
    }

    public static void main(String[] args) throws IOException {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        Main rng = new Main();
        rng.state = Long.parseLong(nums[0]);
        int nodes = Integer.parseInt(nums[1]);
        int fanout = Integer.parseInt(nums[2]);
        int rumors = Integer.parseInt(nums[3]);
        List<Set<Integer>> known = new ArrayList<>(nodes);
        for (int i = 0; i < nodes; i++) {
            known.add(new HashSet<>());
        }
        long messages = 0;
        int t = 0;
        while (true) {
            if (t < rumors) {
                known.get(t * 7919 % nodes).add(t);
            }
            Map<Integer, Set<Integer>> incoming = new HashMap<>();
            for (Set<Integer> m : known) {
                if (m.isEmpty()) {
                    continue;
                }
                for (int k = 0; k < fanout; k++) {
                    int j = rng.below(nodes);
                    boolean lost = rng.below(16) == 0;
                    messages++;
                    if (!lost) {
                        incoming.computeIfAbsent(j, x -> new HashSet<>()).addAll(m);
                    }
                }
            }
            for (Map.Entry<Integer, Set<Integer>> e : incoming.entrySet()) {
                known.get(e.getKey()).addAll(e.getValue());
            }
            t++;
            final int all = rumors;
            if (t >= rumors && known.stream().allMatch(m -> m.size() == all)) {
                break;
            }
        }
        System.out.println(t + " " + messages);
    }
}
