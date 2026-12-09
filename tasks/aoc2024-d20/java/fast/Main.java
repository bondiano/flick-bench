// aoc2024-d20, fast: distances in a flat int array with a margin of wall cells around the grid,
// scanned with precomputed diamond offsets.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    static final int MIN_SAVING = 100;
    /** The largest shortcut radius: no diamond leaves the array. */
    static final int MARGIN = 20;
    static final int WALL = -1;
    static final int UNSEEN = Integer.MAX_VALUE;

    /**
     * The number of shortcuts of at most {@code radius} steps that save at least MIN_SAVING;
     * walls hold -1, so they never save enough.
     */
    static int shortcuts(int[] dist, int[] track, int len, int radius, int width) {
        int k = 2 * radius * radius + 2 * radius + 1;
        int[] delta = new int[k];
        int[] length = new int[k];
        int j = 0;
        for (int dy = -radius; dy <= radius; dy++) {
            int rest = radius - Math.abs(dy);
            for (int dx = -rest; dx <= rest; dx++) {
                delta[j] = dy * width + dx;
                length[j] = Math.abs(dx) + Math.abs(dy);
                j++;
            }
        }
        int count = 0;
        for (int t = 0; t < len; t++) {
            int a = track[t];
            int least = dist[a] + MIN_SAVING;
            for (int i = 0; i < k; i++) {
                if (dist[a + delta[i]] - length[i] >= least) {
                    count++;
                }
            }
        }
        return count;
    }

    public static void main(String[] args) throws IOException {
        byte[] text = Files.readAllBytes(Path.of(args[0]));
        int n = 0;
        while (text[n] != '\n') {
            n++;
        }
        int rows = text.length / (n + 1);
        int width = n + 2 * MARGIN;
        int[] dist = new int[width * (rows + 2 * MARGIN)];
        Arrays.fill(dist, WALL);
        int start = 0;
        int end = 0;
        for (int y = 0; y < rows; y++) {
            for (int x = 0; x < n; x++) {
                byte c = text[y * (n + 1) + x];
                if (c == '#') {
                    continue;
                }
                int i = (y + MARGIN) * width + x + MARGIN;
                dist[i] = UNSEEN;
                if (c == 'S') {
                    start = i;
                } else if (c == 'E') {
                    end = i;
                }
            }
        }
        int[] steps = {1, width, -1, -width};
        int[] track = new int[rows * n];
        int len = 0;
        int cur = start;
        dist[cur] = 0;
        track[len++] = cur;
        while (cur != end) {
            for (int s : steps) {
                if (dist[cur + s] == UNSEEN) {
                    dist[cur + s] = dist[cur] + 1;
                    cur += s;
                    break;
                }
            }
            track[len++] = cur;
        }
        System.out.println(shortcuts(dist, track, len, 2, width) + " " + shortcuts(dist, track, len, 20, width));
    }
}
