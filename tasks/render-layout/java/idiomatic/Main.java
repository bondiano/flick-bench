// render-layout, idiomatic: node objects linked by references, each with its
// own list of children, and a list of all nodes by id.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

public class Main {
    static final long P = 1_000_003;

    enum Axis { ROW, COLUMN }

    static final class Node {
        final Node parent;
        final Axis axis;
        int w;
        int h;
        final int pad;
        int gap;
        final List<Node> children = new ArrayList<>();
        int width;
        int height;
        int x;
        int y;

        Node(Node parent, Axis axis, int w, int h, int pad, int gap) {
            this.parent = parent;
            this.axis = axis;
            this.w = w;
            this.h = h;
            this.pad = pad;
            this.gap = gap;
        }

        /** Sets the size from the children's current sizes. */
        void measure() {
            if (children.isEmpty()) {
                width = w;
                height = h;
                return;
            }
            int sum = 0;
            int most = 0;
            for (Node c : children) {
                if (axis == Axis.ROW) {
                    sum += c.width;
                    most = Math.max(most, c.height);
                } else {
                    sum += c.height;
                    most = Math.max(most, c.width);
                }
            }
            int along = 2 * pad + sum + gap * (children.size() - 1);
            int across = 2 * pad + most;
            width = axis == Axis.ROW ? along : across;
            height = axis == Axis.ROW ? across : along;
        }

        void placeChildren() {
            int cx = x + pad;
            int cy = y + pad;
            for (Node c : children) {
                c.x = cx;
                c.y = cy;
                if (axis == Axis.ROW) {
                    cx += c.width + gap;
                } else {
                    cy += c.height + gap;
                }
            }
        }
    }

    static final class Rng {
        long state;

        Rng(long seed) {
            state = seed;
        }

        int below(int k) {
            state = state * 48271 % 2147483647;
            return (int) (state % k);
        }
    }

    public static void main(String[] args) throws IOException {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        Rng rng = new Rng(Long.parseLong(nums[0]));
        int n = Integer.parseInt(nums[1]);
        int edits = Integer.parseInt(nums[2]);
        List<Node> nodes = new ArrayList<>(n);
        for (int i = 0; i < n; i++) {
            Node parent = i > 0 ? nodes.get(rng.below(i)) : null;
            Axis axis = rng.below(2) == 0 ? Axis.ROW : Axis.COLUMN;
            int w = 1 + rng.below(100);
            int h = 1 + rng.below(30);
            int pad = rng.below(5);
            int gap = rng.below(4);
            Node node = new Node(parent, axis, w, h, pad, gap);
            nodes.add(node);
            if (parent != null) {
                parent.children.add(node);
            }
        }
        // A parent's id is below its children's: decreasing ids is bottom-up.
        for (int i = n - 1; i >= 0; i--) {
            nodes.get(i).measure();
        }
        Node root = nodes.get(0);
        long s = 0;
        for (int e = 0; e < edits; e++) {
            Node v = nodes.get(rng.below(n));
            if (v.children.isEmpty()) {
                v.w = 1 + rng.below(100);
                v.h = 1 + rng.below(30);
            } else {
                v.gap = rng.below(4);
            }
            for (Node u = v; u != null; u = u.parent) {
                u.measure();
            }
            s = (s + root.width * 31L + root.height) % P;
        }
        // Increasing ids is top-down.
        for (Node node : nodes) {
            node.placeChildren();
        }
        long d = 0;
        for (Node v : nodes) {
            d = (d + v.x * 31L + v.y * 17L + v.width * 7L + v.height) % P;
        }
        System.out.println(s + " " + d);
    }
}
