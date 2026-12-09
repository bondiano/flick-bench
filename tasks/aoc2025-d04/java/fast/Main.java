// aoc2025-d04, fast: flat arrays with a border of empty cells (stride W + 2), so neighbours need
// no bounds checks; a count array and one preallocated queue.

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
        boolean[] roll = new boolean[stride * (h + 2)];
        for (int y = 0; y < h; y++) {
            for (int x = 0; x < w; x++) {
                roll[(y + 1) * stride + x + 1] = text[y * (w + 1) + x] == '@';
            }
        }
        int[] offsets = {-stride - 1, -stride, -stride + 1, -1, 1, stride - 1, stride, stride + 1};
        byte[] count = new byte[roll.length];
        int[] queue = new int[w * h];
        int tail = 0;
        for (int y = 1; y <= h; y++) {
            for (int i = y * stride + 1; i <= y * stride + w; i++) {
                if (!roll[i]) {
                    continue;
                }
                int c = 0;
                for (int d : offsets) {
                    if (roll[i + d]) {
                        c++;
                    }
                }
                count[i] = (byte) c;
                if (c < 4) {
                    queue[tail++] = i;
                }
            }
        }
        int accessible = tail;
        int head = 0;
        while (head < tail) {
            int i = queue[head++];
            roll[i] = false;
            for (int d : offsets) {
                int j = i + d;
                if (roll[j] && --count[j] == 3) {
                    queue[tail++] = j;
                }
            }
        }
        System.out.println(accessible + " " + head);
    }
}
