// dist-gossip, fast: flat int[] bit masks allocated once, the minstd step by
// Mersenne reduction, a mask for below(16), and a running count of complete
// nodes kept by injection and delivery.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

public class Main {
    static final long M = 2147483647L;

    static long step(long s) {
        long x = s * 48271;
        long r = (x & M) + (x >>> 31);
        return r >= M ? r - M : r;
    }

    public static void main(String[] args) throws IOException {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        long s = Long.parseLong(nums[0]);
        int nodes = Integer.parseInt(nums[1]);
        int fanout = Integer.parseInt(nums[2]);
        int rumors = Integer.parseInt(nums[3]);
        int full = (1 << rumors) - 1;
        int[] known = new int[nodes];
        int[] incoming = new int[nodes];
        int complete = 0;
        long messages = 0;
        int t = 0;
        while (true) {
            if (t < rumors) {
                int i = t * 7919 % nodes;
                int was = known[i];
                known[i] |= 1 << t;
                if (was != full && known[i] == full) {
                    complete++;
                }
            }
            for (int i = 0; i < nodes; i++) {
                int m = known[i];
                if (m == 0) {
                    continue;
                }
                for (int k = 0; k < fanout; k++) {
                    s = step(s);
                    int j = (int) (s % nodes);
                    s = step(s);
                    if ((s & 15) != 0) {
                        incoming[j] |= m;
                    }
                }
                messages += fanout;
            }
            for (int i = 0; i < nodes; i++) {
                int inc = incoming[i];
                if (inc != 0) {
                    int was = known[i];
                    known[i] = was | inc;
                    incoming[i] = 0;
                    if (was != full && known[i] == full) {
                        complete++;
                    }
                }
            }
            t++;
            if (t >= rumors && complete == nodes) {
                break;
            }
        }
        System.out.println(t + " " + messages);
    }
}
