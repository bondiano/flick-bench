// aoc2024-d12, fast: a flat byte grid with a border of zero bytes (stride W + 2), so neighbours
// need no bounds checks; a visited array and one preallocated stack.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

public class Main {
    public static void main(String[] args) throws IOException {
        byte[] text = Files.readAllBytes(Path.of(args[0]));
        int w = 0;
        while (text[w] != '\n') {
            w++;
        }
        int h = text.length / (w + 1);
        int stride = w + 2;
        byte[] grid = new byte[stride * (h + 2)];
        for (int y = 0; y < h; y++) {
            System.arraycopy(text, y * (w + 1), grid, (y + 1) * stride + 1, w);
        }
        boolean[] seen = new boolean[grid.length];
        int[] stack = new int[w * h];
        int price = 0;
        int discounted = 0;
        for (int y = 1; y <= h; y++) {
            for (int x = 1; x <= w; x++) {
                int start = y * stride + x;
                if (seen[start]) {
                    continue;
                }
                byte c = grid[start];
                seen[start] = true;
                stack[0] = start;
                int top = 1;
                int area = 0;
                int perimeter = 0;
                int corners = 0;
                while (top > 0) {
                    int i = stack[--top];
                    area++;
                    int n = i - stride;
                    int s = i + stride;
                    boolean bn = grid[n] == c;
                    boolean be = grid[i + 1] == c;
                    boolean bs = grid[s] == c;
                    boolean bw = grid[i - 1] == c;
                    perimeter += 4;
                    // A corner on each diagonal: outer when both sides towards it leave the
                    // region, inner when both stay and the diagonal leaves.
                    if (bn == be && (!bn || grid[n + 1] != c)) corners++;
                    if (be == bs && (!be || grid[s + 1] != c)) corners++;
                    if (bs == bw && (!bs || grid[s - 1] != c)) corners++;
                    if (bw == bn && (!bw || grid[n - 1] != c)) corners++;
                    if (bn) {
                        perimeter--;
                        if (!seen[n]) {
                            seen[n] = true;
                            stack[top++] = n;
                        }
                    }
                    if (be) {
                        perimeter--;
                        if (!seen[i + 1]) {
                            seen[i + 1] = true;
                            stack[top++] = i + 1;
                        }
                    }
                    if (bs) {
                        perimeter--;
                        if (!seen[s]) {
                            seen[s] = true;
                            stack[top++] = s;
                        }
                    }
                    if (bw) {
                        perimeter--;
                        if (!seen[i - 1]) {
                            seen[i - 1] = true;
                            stack[top++] = i - 1;
                        }
                    }
                }
                price += area * perimeter;
                discounted += area * corners;
            }
        }
        System.out.println(price + " " + discounted);
    }
}
