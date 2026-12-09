%% aoc2024-d11, fast: maps folded with inline add (no closures per update),
%% digit counts by guard comparisons against powers of ten.
-module(bench).
-export([main/1]).

-define(P, 1000003).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Blinks | Initial] = [binary_to_integer(W)
                          || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    Stones = lists:foldl(fun(N, M) -> add(N, 1, M) end, #{}, Initial),
    {Part1, Last} = run(1, Blinks, Stones, 0),
    io:format("~s~n", [io_lib:format("~b ~b", [Part1, total(Last)])]),
    erlang:halt(0).

run(I, Blinks, Stones, Part1) when I > Blinks -> {Part1, Stones};
run(I, Blinks, Stones0, Part1) ->
    Stones = maps:fold(fun blink/3, #{}, Stones0),
    run(I + 1, Blinks, Stones, if I =:= 25 -> total(Stones); true -> Part1 end).

blink(0, Count, Next) -> add(1, Count, Next);
blink(N, Count, Next) ->
    case half(N) of
        0 -> add(N * 2024, Count, Next);
        Div -> add(N rem Div, Count, add(N div Div, Count, Next))
    end.

%% 10^(D/2) when N has an even number D of digits, else 0.
half(N) when N < 10 -> 0;
half(N) when N < 100 -> 10;
half(N) when N < 1000 -> 0;
half(N) when N < 10000 -> 100;
half(N) when N < 100000 -> 0;
half(N) when N < 1000000 -> 1000;
half(N) when N < 10000000 -> 0;
half(N) when N < 100000000 -> 10000;
half(N) when N < 1000000000 -> 0;
half(N) when N < 10000000000 -> 100000;
half(N) when N < 100000000000 -> 0;
half(N) when N < 1000000000000 -> 1000000;
half(N) when N < 10000000000000 -> 0;
half(N) when N < 100000000000000 -> 10000000;
half(N) when N < 1000000000000000 -> 0;
half(N) when N < 10000000000000000 -> 100000000;
half(N) when N < 100000000000000000 -> 0;
half(N) when N < 1000000000000000000 -> 1000000000;
half(_) -> 0.

add(K, Count, M) ->
    case M of
        #{K := C} when C + Count >= ?P -> M#{K := C + Count - ?P};
        #{K := C} -> M#{K := C + Count};
        _ -> M#{K => Count}
    end.

total(Stones) ->
    maps:fold(fun(_, C, Acc) -> (Acc + C) rem ?P end, 0, Stones).
