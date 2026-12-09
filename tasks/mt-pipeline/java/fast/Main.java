// mt-pipeline, fast: the idiomatic pipeline with batches of 256 values per
// message (workers rewrite a batch in place and pass it on), the Mersenne
// reduction for the minstd step and a mask for mod 1024. An empty batch
// closes a queue: T of them in A, one per finished worker in B.

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ArrayBlockingQueue;
import java.util.concurrent.BlockingQueue;

public class Main {
    static final long M = 2_147_483_647L;
    static final long P = 1_000_003L;
    static final int BATCH = 256;
    static final long[] CLOSED = new long[0];

    static long step(long s) {
        long x = s * 48_271;
        long r = (x & M) + (x >>> 31);
        return r >= M ? r - M : r;
    }

    public static void main(String[] args) throws Exception {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        long seed = Long.parseLong(nums[0]);
        long items = Long.parseLong(nums[1]);
        int capacity = Integer.parseInt(nums[2]);
        int threads = args.length > 1 ? Integer.parseInt(args[1]) : 1;

        BlockingQueue<long[]> a = new ArrayBlockingQueue<>(capacity);
        BlockingQueue<long[]> b = new ArrayBlockingQueue<>(capacity);
        List<Thread> stages = new ArrayList<>();
        stages.add(new Thread(() -> {
            try {
                long s = seed;
                for (long left = items; left > 0; left -= BATCH) {
                    long[] vs = new long[(int) Math.min(left, BATCH)];
                    for (int i = 0; i < vs.length; i++) {
                        s = step(s);
                        vs[i] = s;
                    }
                    a.put(vs);
                }
                for (int w = 0; w < threads; w++) {
                    a.put(CLOSED);
                }
            } catch (InterruptedException e) {
                throw new RuntimeException(e);
            }
        }));
        for (int w = 0; w < threads; w++) {
            stages.add(new Thread(() -> {
                try {
                    for (long[] vs = a.take(); vs != CLOSED; vs = a.take()) {
                        for (int i = 0; i < vs.length; i++) {
                            long v = vs[i];
                            for (int k = 0; k < 32; k++) {
                                v = step(v);
                            }
                            vs[i] = v;
                        }
                        b.put(vs);
                    }
                    b.put(CLOSED);
                } catch (InterruptedException e) {
                    throw new RuntimeException(e);
                }
            }));
        }
        stages.forEach(Thread::start);

        long[] hist = new long[1024];
        long acc = 0;
        for (int open = threads; open > 0; ) {
            long[] ws = b.take();
            if (ws == CLOSED) {
                open--;
                continue;
            }
            for (long w : ws) {
                hist[(int) (w & 1023)]++;
                acc = (acc + (w % P) * (w % 1009)) % P;
            }
        }
        for (Thread t : stages) {
            t.join();
        }
        long h = 0;
        for (int i = 0; i < 1024; i++) {
            h = (h + (hist[i] % P) * (i + 1)) % P;
        }
        System.out.println(h + " " + acc);
    }
}
