// mt-tiles, idiomatic: a fixed thread pool of T workers, worker w takes rows
// w, w + T, ...; an escape method per pixel, partial (S, N) combined after
// invokeAll.

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.Callable;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

public class Main {
    static final int P = 1_000_003;

    record Partial(int s, int n) {}

    /** The escape count of the fixed-point point (cx, cy). */
    static int escape(int cx, int cy, int maxiter) {
        int x = 0;
        int y = 0;
        for (int i = 0; i < maxiter; i++) {
            int x2 = (x * x) >> 12;
            int y2 = (y * y) >> 12;
            if (x2 + y2 > 16384) {
                return i;
            }
            y = ((2 * x * y) >> 12) + cy;
            x = x2 - y2 + cx;
        }
        return maxiter;
    }

    public static void main(String[] args) throws Exception {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        int width = Integer.parseInt(nums[0]);
        int height = Integer.parseInt(nums[1]);
        int maxiter = Integer.parseInt(nums[2]);
        int threads = args.length > 1 ? Integer.parseInt(args[1]) : 1;

        List<Callable<Partial>> jobs = new ArrayList<>();
        for (int w = 0; w < threads; w++) {
            int worker = w;
            jobs.add(() -> {
                int s = 0;
                int n = 0;
                for (int py = worker; py < height; py += threads) {
                    int cy = -6144 + py * 12288 / height;
                    for (int px = 0; px < width; px++) {
                        int count = escape(-10240 + px * 14336 / width, cy, maxiter);
                        s = (s + count) % P;
                        if (count == maxiter) {
                            n++;
                        }
                    }
                }
                return new Partial(s, n);
            });
        }
        ExecutorService pool = Executors.newFixedThreadPool(threads);
        int s = 0;
        int n = 0;
        try {
            for (Future<Partial> f : pool.invokeAll(jobs)) {
                Partial part = f.get();
                s = (s + part.s()) % P;
                n += part.n();
            }
        } finally {
            pool.shutdown();
        }
        System.out.println(s + " " + n);
    }
}
