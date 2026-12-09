// mt-histogram, fast: plain threads writing into preallocated per-worker arrays,
// Mersenne reduction for the minstd step and a mask for `mod 1024`.

import java.nio.file.Files;
import java.nio.file.Path;

public class Main {
    static final long M = 2_147_483_647L;
    static final long P = 1_000_003L;

    static long step(long s) {
        long x = s * 48_271;
        long r = (x & M) + (x >>> 31);
        return r >= M ? r - M : r;
    }

    public static void main(String[] args) throws Exception {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        long seed = Long.parseLong(nums[0]);
        int chunks = Integer.parseInt(nums[1]);
        long perChunk = Long.parseLong(nums[2]);
        int threads = args.length > 1 ? Integer.parseInt(args[1]) : 1;

        long[][] hists = new long[threads][1024];
        long[] accs = new long[threads];
        Thread[] workers = new Thread[threads];
        for (int w = 0; w < threads; w++) {
            int worker = w;
            workers[w] = new Thread(() -> {
                long[] hist = hists[worker];
                long acc = 0;
                for (int c = worker; c < chunks; c += threads) {
                    long s = 1 + (seed + (long) c * 7919) % (M - 1);
                    for (long i = 0; i < perChunk; i++) {
                        s = step(s);
                        hist[(int) (s & 1023)]++;
                        acc = (acc + (s % P) * (s % 1009)) % P;
                    }
                }
                accs[worker] = acc;
            });
            workers[w].start();
        }
        for (Thread t : workers) {
            t.join();
        }

        long[] hist = new long[1024];
        long acc = 0;
        for (int w = 0; w < threads; w++) {
            for (int b = 0; b < 1024; b++) {
                hist[b] += hists[w][b];
            }
            acc = (acc + accs[w]) % P;
        }
        long h = 0;
        for (int b = 0; b < 1024; b++) {
            h = (h + (hist[b] % P) * (b + 1)) % P;
        }
        System.out.println(h + " " + acc);
    }
}
