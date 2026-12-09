// render-keyed-diff, fast: rows are dense ids in an int[]; labels, versions and
// old positions live in arrays indexed by id with generation stamps, buffers are
// reused, an update bumps a version instead of comparing strings, and the stable
// sort is a bottom-up merge sort over the id array.

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;

public class Main {
    static final String[] ADJ = {
        "quick", "silent", "brave", "tiny", "bright", "calm", "eager", "fancy", "gentle", "happy",
        "jolly", "kind", "lively", "merry", "nimble", "odd", "proud", "quiet", "rapid", "witty",
    };
    static final String[] COLOUR = {
        "red", "amber", "green", "teal", "blue", "indigo", "violet", "white", "black", "grey",
    };
    static final String[] NOUN = {
        "table", "lamp", "river", "cloud", "piano", "garden", "rocket", "pencil", "window", "bridge",
        "candle", "harbor",
    };
    static final long P = 1_000_003;

    long state;
    // Ids start at 1: slot 0 is a placeholder. Every id-indexed array has the same capacity.
    int nextId = 1;
    String[] labels = new String[1 << 12];
    int[] version = new int[1 << 12];
    // oldStamp[id] == generation marks id as present before the operation, newStamp after it.
    int[] oldStamp = new int[1 << 12];
    int[] newStamp = new int[1 << 12];
    int[] oldPos = new int[1 << 12];
    int[] oldVersion = new int[1 << 12];
    int generation;

    int[] list = new int[1 << 12];
    int len;
    int[] old = new int[1 << 12];
    int oldLen;
    int[] tmp = new int[1 << 12];
    int[] tails = new int[1 << 12];
    long inserted;
    long removed;
    long updated;
    long moved;

    int below(int k) {
        state = state * 48_271 % 2_147_483_647L;
        return (int) (state % k);
    }

    int newRow() {
        int a = below(20);
        int c = below(10);
        int n = below(12);
        int id = nextId++;
        if (id == labels.length) {
            int cap = labels.length * 2;
            labels = Arrays.copyOf(labels, cap);
            version = Arrays.copyOf(version, cap);
            oldStamp = Arrays.copyOf(oldStamp, cap);
            newStamp = Arrays.copyOf(newStamp, cap);
            oldPos = Arrays.copyOf(oldPos, cap);
            oldVersion = Arrays.copyOf(oldVersion, cap);
        }
        labels[id] = ADJ[a] + " " + COLOUR[c] + " " + NOUN[n];
        return id;
    }

    void reserve(int size) {
        if (size > list.length) {
            list = Arrays.copyOf(list, Math.max(size, list.length * 2));
        }
    }

    void push(int id) {
        reserve(len + 1);
        list[len++] = id;
    }

    void snapshot() {
        generation++;
        if (old.length < list.length) {
            old = new int[list.length];
        }
        System.arraycopy(list, 0, old, 0, len);
        oldLen = len;
        for (int i = 0; i < len; i++) {
            int id = list[i];
            oldStamp[id] = generation;
            oldPos[id] = i;
            oldVersion[id] = version[id];
        }
    }

    void diff() {
        int g = generation;
        for (int i = 0; i < len; i++) {
            newStamp[list[i]] = g;
        }
        for (int i = 0; i < oldLen; i++) {
            if (newStamp[old[i]] != g) {
                removed++;
            }
        }
        if (tails.length < len) {
            tails = new int[list.length];
        }
        int kept = 0;
        int lis = 0;
        for (int i = 0; i < len; i++) {
            int id = list[i];
            if (oldStamp[id] != g) {
                inserted++;
                continue;
            }
            if (oldVersion[id] != version[id]) {
                updated++;
            }
            kept++;
            int v = oldPos[id];
            int lo = 0;
            int hi = lis;
            while (lo < hi) {
                int mid = (lo + hi) >>> 1;
                if (tails[mid] < v) {
                    lo = mid + 1;
                } else {
                    hi = mid;
                }
            }
            tails[lo] = v;
            if (lo == lis) {
                lis++;
            }
        }
        moved += kept - lis;
    }

    void sortByLabel() {
        if (tmp.length < list.length) {
            tmp = new int[list.length];
        }
        int[] a = list;
        int[] b = tmp;
        for (int width = 1; width < len; width *= 2) {
            for (int lo = 0; lo < len; lo += 2 * width) {
                int mid = Math.min(lo + width, len);
                int hi = Math.min(lo + 2 * width, len);
                int i = lo;
                int j = mid;
                int k = lo;
                while (i < mid && j < hi) {
                    // Take the right element only when strictly smaller: keeps the sort stable.
                    b[k++] = labels[a[j]].compareTo(labels[a[i]]) < 0 ? a[j++] : a[i++];
                }
                while (i < mid) {
                    b[k++] = a[i++];
                }
                while (j < hi) {
                    b[k++] = a[j++];
                }
            }
            int[] t = a;
            a = b;
            b = t;
        }
        list = a;
        tmp = b;
    }

    void apply(int k, int n) {
        switch (k) {
            case 0 -> {
                len = 0;
                for (int i = 0; i < n; i++) {
                    push(newRow());
                }
            }
            case 1 -> {
                for (int i = 0; i < len; i += 10) {
                    int id = list[i];
                    labels[id] = labels[id] + " !!!";
                    version[id]++;
                }
            }
            case 2 -> {
                if (len >= 4) {
                    int t = list[1];
                    list[1] = list[len - 2];
                    list[len - 2] = t;
                }
            }
            case 3 -> {
                if (len > 0) {
                    int i = below(len);
                    System.arraycopy(list, i + 1, list, i, len - i - 1);
                    len--;
                }
            }
            case 4 -> {
                for (int i = 0; i < n; i++) {
                    push(newRow());
                }
            }
            case 5 -> sortByLabel();
            case 6 -> {
                int w = 0;
                for (int r = 0; r < len; r++) {
                    if (list[r] % 3 != 0) {
                        list[w++] = list[r];
                    }
                }
                len = w;
                for (int j = 0; j < 10; j++) {
                    int i = below(len + 1);
                    int id = newRow();
                    reserve(len + 1);
                    System.arraycopy(list, i, list, i + 1, len - i);
                    list[i] = id;
                    len++;
                }
            }
            default -> {
                if (len > 2 * n) {
                    System.arraycopy(list, len - n, list, 0, n);
                    len = n;
                }
            }
        }
    }

    public static void main(String[] args) throws IOException {
        String[] nums = Files.readString(Path.of(args[0])).trim().split("\\s+");
        int n = Integer.parseInt(nums[1]);
        int rounds = Integer.parseInt(nums[2]);
        Main m = new Main();
        m.state = Long.parseLong(nums[0]);
        for (int round = 0; round < rounds; round++) {
            for (int k = 0; k < 8; k++) {
                m.snapshot();
                m.apply(k, n);
                m.diff();
            }
        }
        long h = 0;
        for (int i = 0; i < m.len; i++) {
            int id = m.list[i];
            h = (h * 31 + id % P) % P;
            String label = m.labels[id];
            for (int j = 0; j < label.length(); j++) {
                h = (h * 31 + label.charAt(j)) % P;
            }
        }
        System.out.println(m.inserted + " " + m.removed + " " + m.updated + " " + m.moved + " " + h);
    }
}
