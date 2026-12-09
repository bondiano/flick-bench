// aoc2024-d06, fast: flat byte grid, direction bit sets with generation stamps.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

public class Main {
    static final int[] DX = {0, 1, 0, -1};
    static final int[] DY = {-1, 0, 1, 0};

    final byte[] grid;
    final int width;
    final int height;
    final int start;
    // stamp[i] == generation marks cell i as seen in this walk; dirs[i] holds its direction bits.
    final int[] stamp;
    final byte[] dirs;
    int generation;
    // Cells of the first walk, in visiting order.
    final int[] path;
    int pathLen;

    Main(byte[] grid, int width, int height, int start) {
        this.grid = grid;
        this.width = width;
        this.height = height;
        this.start = start;
        this.stamp = new int[width * height];
        this.dirs = new byte[width * height];
        this.path = new int[width * height];
    }

    /** Walks from the start; false when it loops. Records first visits into path when asked. */
    boolean run(boolean record) {
        int g = ++generation;
        int w = width;
        int h = height;
        int x = start % w;
        int y = start / w;
        int d = 0;
        while (true) {
            int i = y * w + x;
            if (stamp[i] != g) {
                stamp[i] = g;
                dirs[i] = 0;
                if (record) {
                    path[pathLen++] = i;
                }
            }
            int bit = 1 << d;
            if ((dirs[i] & bit) != 0) {
                return false;
            }
            dirs[i] |= (byte) bit;
            int nx = x + DX[d];
            int ny = y + DY[d];
            if (nx < 0 || ny < 0 || nx >= w || ny >= h) {
                return true;
            }
            if (grid[ny * w + nx] == '#') {
                d = (d + 1) & 3;
            } else {
                x = nx;
                y = ny;
            }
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
        for (byte b : text) {
            if (b != '\n' && b != '\r') {
                if (b == '^') {
                    start = size;
                }
                grid[size++] = b;
            }
        }
        Main m = new Main(grid, width, size / width, start);
        m.run(true);
        int loops = 0;
        for (int k = 0; k < m.pathLen; k++) {
            int c = m.path[k];
            if (c == start) {
                continue;
            }
            grid[c] = '#';
            if (!m.run(false)) {
                loops++;
            }
            grid[c] = '.';
        }
        System.out.println(m.pathLen + " " + loops);
    }
}
