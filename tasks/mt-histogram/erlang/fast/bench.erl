%% mt-histogram, fast: the parent preallocates one counters array per worker
%% before spawning T worker processes; each fills its own array, sends its
%% accumulator back, and the parent merges the arrays. Mersenne reduction for
%% the minstd step and a mask for mod 1024.
-module(bench).
-export([main/1]).

-define(M, 2147483647).
-define(P, 1000003).

main([Path | Rest]) ->
    T = case Rest of
            [] -> 1;
            [Ts | _] -> list_to_integer(Ts)
        end,
    {ok, Text} = file:read_file(Path),
    [Seed, Chunks, PerChunk] = [binary_to_integer(W)
                                || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    Hists = [counters:new(1024, []) || _ <- lists:seq(1, T)],
    Parent = self(),
    Workers = [spawn_link(fun() ->
                                  Parent ! {self(), chunks(W, T, Chunks, Seed, PerChunk, Hist, 0)}
                          end)
               || {W, Hist} <- lists:enumerate(0, Hists)],
    Acc = lists:foldl(fun(Pid, A) -> receive {Pid, Part} -> (A + Part) rem ?P end end,
                      0, Workers),
    H = lists:foldl(fun(B, H) ->
                            N = lists:foldl(fun(Hist, N) -> N + counters:get(Hist, B + 1) end,
                                            0, Hists),
                            (H + (N rem ?P) * (B + 1)) rem ?P
                    end, 0, lists:seq(0, 1023)),
    io:format("~s~n", [io_lib:format("~b ~b", [H, Acc])]),
    erlang:halt(0).

chunks(C, _, Chunks, _, _, _, Acc) when C >= Chunks ->
    Acc;
chunks(C, T, Chunks, Seed, PerChunk, Hist, Acc) ->
    S = 1 + (Seed + C * 7919) rem (?M - 1),
    chunks(C + T, T, Chunks, Seed, PerChunk, Hist, draw(S, PerChunk, Hist, Acc)).

draw(_, 0, _, Acc) ->
    Acc;
draw(S0, N, Hist, Acc) ->
    X = S0 * 48271,
    R = (X band ?M) + (X bsr 31),
    S = if R >= ?M -> R - ?M; true -> R end,
    counters:add(Hist, (S band 1023) + 1, 1),
    draw(S, N - 1, Hist, (Acc + (S rem ?P) * (S rem 1009)) rem ?P).
