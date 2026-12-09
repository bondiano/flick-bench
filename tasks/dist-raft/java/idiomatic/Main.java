// dist-raft, idiomatic: an object per node with its log in an ArrayList of
// entry records; replication truncates a follower's log to the common prefix
// and appends the leader's suffix.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;
import java.util.stream.IntStream;

public class Main {
    static final long P = 1000003;

    record Entry(int term, int value) {}

    static final class Node {
        final int id;
        int term;
        final List<Entry> log = new ArrayList<>();
        int commit;
        boolean lead;
        int side;

        Node(int id) {
            this.id = id;
        }

        int lastTerm() {
            return log.isEmpty() ? 0 : log.get(log.size() - 1).term();
        }
    }

    static long state;

    static int below(int k) {
        state = state * 48271 % 2147483647;
        return (int) (state % k);
    }

    /** Elects a leader on side s unless it has one with its highest term. */
    static void elect(List<Node> nodes, int s) {
        List<Node> onSide = nodes.stream().filter(nd -> nd.side == s).toList();
        int high = onSide.stream().mapToInt(nd -> nd.term).max().orElse(0);
        if (onSide.stream().anyMatch(nd -> nd.lead && nd.term == high)) {
            return;
        }
        int term = 1 + nodes.stream().mapToInt(nd -> nd.term).max().orElse(0);
        Node candidate = onSide.stream()
                .max(Comparator.comparingInt(Node::lastTerm)
                        .thenComparingInt((Node nd) -> nd.log.size())
                        .thenComparing(nd -> -nd.id))
                .orElseThrow();
        for (Node nd : onSide) {
            nd.term = term;
            nd.lead = false;
        }
        candidate.lead = true;
    }

    /** The leader overwrites the logs of the nodes on its side: the number of entries truncated. */
    static long replicate(List<Node> nodes, Node leader) {
        long truncated = 0;
        for (Node f : nodes) {
            if (f == leader || f.side != leader.side) {
                continue;
            }
            if (f.term > leader.term) {
                leader.lead = false;
                break;
            }
            f.term = leader.term;
            f.lead = false;
            int p = Math.min(leader.log.size(), f.log.size());
            while (p > 0 && leader.log.get(p - 1).term() != f.log.get(p - 1).term()) {
                p--;
            }
            truncated += f.log.size() - p;
            f.log.subList(p, f.log.size()).clear();
            f.log.addAll(leader.log.subList(p, leader.log.size()));
        }
        return truncated;
    }

    public static void main(String[] args) throws IOException {
        long[] nums = Arrays.stream(Files.readString(Path.of(args[0])).trim().split("\\s+"))
                .mapToLong(Long::parseLong)
                .toArray();
        state = nums[0];
        int n = (int) nums[1];
        long ticks = nums[2];
        int rate = (int) nums[3];
        List<Node> nodes = IntStream.range(0, n).mapToObj(Node::new).toList();
        nodes.get(0).lead = true;
        long truncated = 0;
        for (long t = 0; t < ticks; t++) {
            if (below(rate) == 0) {
                for (Node nd : nodes) {
                    nd.side = below(2);
                }
            }
            long ones = nodes.stream().filter(nd -> nd.side == 1).count();
            int majority = ones > n / 2 ? 1 : 0;
            elect(nodes, majority);
            for (Node nd : nodes) {
                if (nd.lead) {
                    nd.log.add(new Entry(nd.term, below(1000000)));
                }
            }
            for (Node nd : nodes) {
                if (nd.lead) {
                    truncated += replicate(nodes, nd);
                }
            }
            nodes.stream()
                    .filter(nd -> nd.lead && nd.side == majority && !nd.log.isEmpty() && nd.lastTerm() == nd.term)
                    .findFirst()
                    .ifPresent(leader -> {
                        for (Node nd : nodes) {
                            if (nd.side == majority) {
                                nd.commit = leader.log.size();
                            }
                        }
                    });
        }
        int c = nodes.stream().mapToInt(nd -> nd.commit).max().orElse(0);
        List<Entry> log = nodes.stream().filter(nd -> nd.commit == c).findFirst().orElseThrow().log;
        long d = 0;
        for (int k = 0; k < c; k++) {
            d = (d + (k + 1L) * log.get(k).value()) % P;
        }
        System.out.println(c + " " + d + " " + truncated);
    }
}
