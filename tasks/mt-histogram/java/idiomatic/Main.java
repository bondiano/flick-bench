// mt-histogram, idiomatic: a fixed thread pool of T workers, worker w takes chunks
// w, w + T, ...; partial results merged after invokeAll.

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.Callable;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

public class Main {
    static final long M = 2_147_483_647L;
    static final long P = 1_000_003L;

    static final class Partial {
        final long[] hist = new long[1024];
        long acc;
    }

    static void chunk(long seed, long c, long perChunk, Partial part) {
        long s = 1 + (seed + c * 7919) % (M - 1);
        for (long i = 0; i < perChunk; i++) {
            s = s * 48_271 % M;
            part.hist[(int) (s % 1024)]++;
            part.acc = (part.acc + (s % P) * (s % 1009)) % P;
        }
    }

    public static void main(String[] args) throws Exception {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        long seed = Long.parseLong(nums[0]);
        int chunks = Integer.parseInt(nums[1]);
        long perChunk = Long.parseLong(nums[2]);
        int threads = args.length > 1 ? Integer.parseInt(args[1]) : 1;

        List<Callable<Partial>> jobs = new ArrayList<>();
        for (int w = 0; w < threads; w++) {
            int worker = w;
            jobs.add(() -> {
                Partial part = new Partial();
                for (int c = worker; c < chunks; c += threads) {
                    chunk(seed, c, perChunk, part);
                }
                return part;
            });
        }
        ExecutorService pool = Executors.newFixedThreadPool(threads);
        List<Partial> partials = new ArrayList<>();
        try {
            for (Future<Partial> f : pool.invokeAll(jobs)) {
                partials.add(f.get());
            }
        } finally {
            pool.shutdown();
        }

        long[] hist = new long[1024];
        long acc = 0;
        for (Partial part : partials) {
            for (int b = 0; b < 1024; b++) {
                hist[b] += part.hist[b];
            }
            acc = (acc + part.acc) % P;
        }
        long h = 0;
        for (int b = 0; b < 1024; b++) {
            h = (h + (hist[b] % P) * (b + 1)) % P;
        }
        System.out.println(h + " " + acc);
    }
}
