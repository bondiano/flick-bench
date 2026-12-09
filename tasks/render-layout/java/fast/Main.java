// render-layout, fast: structure of int arrays. A node's size and position
// take two slots each, at 2 * v + axis (axis 0 is x and width, 1 is y and
// height), so rows and columns share one code path along the main axis
// axis[v]; the children are in CSR form (start, kids), ordered by id.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    static final int P = 1_000_003;

    long state;
    int[] parent;
    int[] axis;
    int[] pad;
    int[] gap;
    int[] leaf;
    int[] size;
    int[] start;
    int[] kids;

    int below(int k) {
        state = state * 48271 % 2147483647;
        return (int) (state % k);
    }

    void measure(int v) {
        int s = start[v];
        int e = start[v + 1];
        if (s == e) {
            size[2 * v] = leaf[2 * v];
            size[2 * v + 1] = leaf[2 * v + 1];
            return;
        }
        int a = axis[v];
        int main = 0;
        int cross = 0;
        for (int j = s; j < e; j++) {
            int c = kids[j];
            main += size[2 * c + a];
            cross = Math.max(cross, size[2 * c + 1 - a]);
        }
        int pad2 = 2 * pad[v];
        size[2 * v + a] = pad2 + main + gap[v] * (e - s - 1);
        size[2 * v + 1 - a] = pad2 + cross;
    }

    String run(int n, int edits) {
        parent = new int[n];
        axis = new int[n];
        pad = new int[n];
        gap = new int[n];
        leaf = new int[2 * n];
        size = new int[2 * n];
        start = new int[n + 1];
        kids = new int[Math.max(n - 1, 0)];
        parent[0] = -1;
        for (int i = 0; i < n; i++) {
            if (i > 0) {
                parent[i] = below(i);
            }
            axis[i] = below(2);
            leaf[2 * i] = 1 + below(100);
            leaf[2 * i + 1] = 1 + below(30);
            pad[i] = below(5);
            gap[i] = below(4);
        }
        // CSR: count, prefix-sum, then fill in id order so children stay sorted.
        for (int i = 1; i < n; i++) {
            start[parent[i] + 1]++;
        }
        for (int v = 0; v < n; v++) {
            start[v + 1] += start[v];
        }
        int[] fill = Arrays.copyOf(start, n);
        for (int i = 1; i < n; i++) {
            kids[fill[parent[i]]++] = i;
        }
        // Parents have smaller ids than their children: decreasing ids is bottom-up.
        for (int v = n - 1; v >= 0; v--) {
            measure(v);
        }
        long s = 0;
        for (int e = 0; e < edits; e++) {
            int v = below(n);
            if (start[v] == start[v + 1]) {
                leaf[2 * v] = 1 + below(100);
                leaf[2 * v + 1] = 1 + below(30);
            } else {
                gap[v] = below(4);
            }
            for (int u = v; u >= 0; u = parent[u]) {
                measure(u);
            }
            s = (s + size[0] * 31L + size[1]) % P;
        }
        // Increasing ids is top-down.
        int[] pos = new int[2 * n];
        for (int v = 0; v < n; v++) {
            int a = axis[v];
            int at = pos[2 * v + a] + pad[v];
            int cross = pos[2 * v + 1 - a] + pad[v];
            for (int j = start[v]; j < start[v + 1]; j++) {
                int c = kids[j];
                pos[2 * c + a] = at;
                pos[2 * c + 1 - a] = cross;
                at += size[2 * c + a] + gap[v];
            }
        }
        long d = 0;
        for (int v = 0; v < n; v++) {
            d = (d + pos[2 * v] * 31L + pos[2 * v + 1] * 17L + size[2 * v] * 7L + size[2 * v + 1]) % P;
        }
        return s + " " + d;
    }

    public static void main(String[] args) throws IOException {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        Main m = new Main();
        m.state = Long.parseLong(nums[0]);
        System.out.println(m.run(Integer.parseInt(nums[1]), Integer.parseInt(nums[2])));
    }
}
