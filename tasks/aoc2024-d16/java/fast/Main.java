// aoc2024-d16, fast: flat cost arrays over states cell*4+facing and a
// hand-written binary heap of packed keys cost<<shift | state.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    static final int UNSEEN = Integer.MAX_VALUE;

    final byte[] grid;
    final int states;
    final int shift;
    long[] heap = new long[1024];
    int len;

    Main(byte[] grid, int size) {
        this.grid = grid;
        this.states = size * 4;
        this.shift = 32 - Integer.numberOfLeadingZeros(states - 1);
    }

    void push(long key) {
        if (len == heap.length) {
            heap = Arrays.copyOf(heap, len * 2);
        }
        int i = len++;
        while (i > 0) {
            int parent = (i - 1) >>> 1;
            if (heap[parent] <= key) {
                break;
            }
            heap[i] = heap[parent];
            i = parent;
        }
        heap[i] = key;
    }

    long pop() {
        long top = heap[0];
        long last = heap[--len];
        int i = 0;
        while (true) {
            int child = 2 * i + 1;
            if (child >= len) {
                break;
            }
            if (child + 1 < len && heap[child + 1] < heap[child]) {
                child++;
            }
            if (heap[child] >= last) {
                break;
            }
            heap[i] = heap[child];
            i = child;
        }
        heap[i] = last;
        return top;
    }

    /** The cheapest cost of every state from the seeds; a step moves cell c facing d to c + steps[d]. */
    int[] search(int[] seeds, int[] steps) {
        int[] dist = new int[states];
        Arrays.fill(dist, UNSEEN);
        long mask = (1L << shift) - 1;
        for (int s : seeds) {
            dist[s] = 0;
            push(s);
        }
        while (len > 0) {
            long key = pop();
            int cost = (int) (key >>> shift);
            int s = (int) (key & mask);
            if (cost > dist[s]) {
                continue;
            }
            int c = s >> 2;
            int d = s & 3;
            int ahead = c + steps[d];
            if (grid[ahead] != '#') {
                relax(dist, ahead * 4 + d, cost + 1);
            }
            relax(dist, c * 4 + ((d + 1) & 3), cost + 1000);
            relax(dist, c * 4 + ((d + 3) & 3), cost + 1000);
        }
        return dist;
    }

    void relax(int[] dist, int t, int next) {
        if (next < dist[t]) {
            dist[t] = next;
            push((long) next << shift | t);
        }
    }

    public static void main(String[] args) throws IOException {
        byte[] text = Files.readAllBytes(Path.of(args[0]));
        int width = 0;
        while (text[width] != '\n' && text[width] != '\r') {
            width++;
        }
        byte[] grid = new byte[text.length];
        int size = 0;
        int start = -1;
        int end = -1;
        for (byte b : text) {
            if (b != '\n' && b != '\r') {
                if (b == 'S') {
                    start = size;
                } else if (b == 'E') {
                    end = size;
                }
                grid[size++] = b;
            }
        }
        Main m = new Main(grid, size);
        int[] forward = m.search(new int[] {start * 4}, new int[] {1, width, -1, -width});
        int[] ends = {end * 4, end * 4 + 1, end * 4 + 2, end * 4 + 3};
        int[] backward = m.search(ends, new int[] {-1, -width, 1, width});
        int best = UNSEEN;
        for (int s : ends) {
            best = Math.min(best, forward[s]);
        }
        int tiles = 0;
        for (int c = 0; c < size; c++) {
            for (int d = 0; d < 4; d++) {
                int f = forward[c * 4 + d];
                int b = backward[c * 4 + d];
                if (f != UNSEEN && b != UNSEEN && f + b == best) {
                    tiles++;
                    break;
                }
            }
        }
        System.out.println(best + " " + tiles);
    }
}
