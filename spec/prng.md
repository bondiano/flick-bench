# minstd

All random data in this corpus comes from the Park–Miller "minimal standard"
generator with multiplier 48271:

```
M = 2147483647          (2^31 - 1)
next(s) = s * 48271 mod M
```

The state is an integer in `1 ..= M - 1`. A stream seeded with `s` yields
`next(s)`, `next(next(s))`, and so on. `below(k)` is `next() mod k`.

The product `s * 48271` needs 47 bits. Languages without 64-bit integers
(Flick's `Int`) use Schrage's method, which gives identical results with
32-bit intermediates:

```
q = 44488, r = 3399      (M = 48271 * q + r)
t = 48271 * (s mod q) - r * (s div q)
next(s) = t if t > 0 else t + M
```

## Test vectors

| seed | first values |
|-|-|
| 1 | 48271, 182605794, 1291394886, 1914720637, 2078669041 |
| 42 | 2027382, 1226992407, 551494037, 961371815, 1404753842 |
| 2147483646 | 2147435376, 1964877853, 856088761 |
