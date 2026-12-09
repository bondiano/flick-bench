// mt-tiles, fast: plain threads over interleaved rows writing into preallocated
// per-worker slots, the escape loop inlined with the real parts precomputed once.

import java.nio.file.Files;
import java.nio.file.Path;

public class Main {
    static final int P = 1_000_003;

    public static void main(String[] args) throws Exception {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        int width = Integer.parseInt(nums[0]);
        int height = Integer.parseInt(nums[1]);
        int maxiter = Integer.parseInt(nums[2]);
        int threads = args.length > 1 ? Integer.parseInt(args[1]) : 1;

        int[] cxs = new int[width];
        for (int px = 0; px < width; px++) {
            cxs[px] = -10240 + px * 14336 / width;
        }
        int[] sums = new int[threads];
        int[] counts = new int[threads];
        Thread[] workers = new Thread[threads];
        for (int w = 0; w < threads; w++) {
            int worker = w;
            workers[w] = new Thread(() -> {
                int s = 0;
                int n = 0;
                for (int py = worker; py < height; py += threads) {
                    int cy = -6144 + py * 12288 / height;
                    for (int cx : cxs) {
                        int x = 0;
                        int y = 0;
                        int i = 0;
                        for (; i < maxiter; i++) {
                            int x2 = (x * x) >> 12;
                            int y2 = (y * y) >> 12;
                            if (x2 + y2 > 16384) {
                                break;
                            }
                            y = ((2 * x * y) >> 12) + cy;
                            x = x2 - y2 + cx;
                        }
                        s = (s + i) % P;
                        if (i == maxiter) {
                            n++;
                        }
                    }
                }
                sums[worker] = s;
                counts[worker] = n;
            });
            workers[w].start();
        }
        for (Thread t : workers) {
            t.join();
        }

        int s = 0;
        int n = 0;
        for (int w = 0; w < threads; w++) {
            s = (s + sums[w]) % P;
            n += counts[w];
        }
        System.out.println(s + " " + n);
    }
}
