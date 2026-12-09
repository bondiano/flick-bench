// mt-pipeline, idiomatic: ArrayBlockingQueues of capacity values, one thread
// per stage and per worker; one message per value. A queue cannot be closed,
// so a sentinel (0, never a minstd state) closes it: T of them in A, one per
// finished worker in B.

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ArrayBlockingQueue;
import java.util.concurrent.BlockingQueue;

public class Main {
    static final long M = 2_147_483_647L;
    static final long P = 1_000_003L;
    static final Long CLOSED = 0L;

    static long next(long s) {
        return s * 48_271 % M;
    }

    public static void main(String[] args) throws Exception {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        long seed = Long.parseLong(nums[0]);
        long items = Long.parseLong(nums[1]);
        int capacity = Integer.parseInt(nums[2]);
        int threads = args.length > 1 ? Integer.parseInt(args[1]) : 1;

        BlockingQueue<Long> a = new ArrayBlockingQueue<>(capacity);
        BlockingQueue<Long> b = new ArrayBlockingQueue<>(capacity);
        List<Thread> stages = new ArrayList<>();
        stages.add(new Thread(() -> {
            try {
                long s = seed;
                for (long i = 0; i < items; i++) {
                    s = next(s);
                    a.put(s);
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
                    for (long v = a.take(); v != CLOSED; v = a.take()) {
                        for (int k = 0; k < 32; k++) {
                            v = next(v);
                        }
                        b.put(v);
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
            long w = b.take();
            if (w == CLOSED) {
                open--;
            } else {
                hist[(int) (w % 1024)]++;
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
