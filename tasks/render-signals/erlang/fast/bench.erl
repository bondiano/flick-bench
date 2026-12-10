%% render-signals, fast: forward edges in flat tuples (CSR), reverse edges,
%% values, a binary min-heap of ids and per-batch stamps for "written" and
%% "queued" in preallocated atomics arrays (1-based: id I is at I + 1).
-module(bench).
-export([main/1]).

-define(P, 1000003).

-record(g, {s, values, start, dep, op, rev_start, rev, queued, heap, written, before}).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Batches, Batch] = [binary_to_integer(W)
                                 || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    S = N div 8,
    Values = atomics:new(N, []),
    Rng1 = lists:foldl(fun(I, R0) ->
                               {V, R} = below(1000, R0),
                               atomics:put(Values, I + 1, V),
                               R
                       end, Seed, lists:seq(0, S - 1)),
    RevStart = atomics:new(N + 1, []),
    {Rng2, DepRev, StartRev, OpRev} = draw(S, N, RevStart, Rng1, [], [0], []),
    %% Derived signal J (id S + J) reads Dep elements start[J] + 1 .. start[J + 1].
    G0 = #g{s = S, values = Values, start = list_to_tuple(lists:reverse(StartRev)),
            dep = list_to_tuple(lists:reverse(DepRev)), op = list_to_tuple(lists:reverse(OpRev))},
    [atomics:put(Values, I + 1, eval(I, G0)) || I <- lists:seq(S, N - 1)],
    lists:foldl(fun(I, Acc) ->
                        T = Acc + atomics:get(RevStart, I),
                        atomics:put(RevStart, I, T),
                        T
                end, 0, lists:seq(1, N + 1)),
    %% Dependents of I: rev elements rev_start[I] + 1 .. rev_start[I + 1]
    %% (rev_start[I] is at atomics index I + 1).
    Edges = tuple_size(G0#g.dep),
    Rev = atomics:new(max(Edges, 1), []),
    Fill = atomics:new(N, []),
    [atomics:put(Fill, I, atomics:get(RevStart, I)) || I <- lists:seq(1, N)],
    lists:foreach(fun(J) ->
                          lists:foreach(fun(E) ->
                                                D = element(E, G0#g.dep),
                                                Pos = atomics:add_get(Fill, D + 1, 1),
                                                atomics:put(Rev, Pos, S + J)
                                        end, lists:seq(element(J + 1, G0#g.start) + 1,
                                                       element(J + 2, G0#g.start)))
                  end, lists:seq(0, N - S - 1)),
    G = G0#g{rev_start = RevStart, rev = Rev, queued = atomics:new(N, []),
             heap = atomics:new(N, []), written = atomics:new(max(S, 1), []),
             before = atomics:new(max(S, 1), [])},
    {R, H} = batches(1, Batches, Batch, Rng2, 0, 0, G),
    F = lists:foldl(fun(I, Acc) -> (Acc + (I + 1) * atomics:get(Values, I + 1)) rem ?P end,
                    0, lists:seq(0, N - 1)),
    io:format("~b ~b ~b~n", [R, H, F]),
    erlang:halt(0).

below(K, S0) ->
    S = S0 * 48271 rem 2147483647,
    {S rem K, S}.

draw(I, N, _, Rng, Dep, Start, Op) when I == N ->
    {Rng, Dep, Start, Op};
draw(I, N, RevStart, Rng0, Dep0, [Top | _] = Start, Op) ->
    {K, Rng1} = below(3, Rng0),
    {Rng2, Dep} = draw_deps(K + 1, I, RevStart, Rng1, Dep0),
    {O, Rng} = below(3, Rng2),
    draw(I + 1, N, RevStart, Rng, Dep, [Top + K + 1 | Start], [O | Op]).

draw_deps(0, _, _, Rng, Dep) ->
    {Rng, Dep};
draw_deps(K, I, RevStart, Rng0, Dep) ->
    {D, Rng} = below(I, Rng0),
    atomics:add(RevStart, D + 2, 1),
    draw_deps(K - 1, I, RevStart, Rng, [D | Dep]).

value(I, #g{values = Values}) -> atomics:get(Values, I + 1).

eval(I, #g{s = S, start = Start, dep = Dep, op = Op} = G) ->
    Lo = element(I - S + 1, Start) + 1,
    Hi = element(I - S + 2, Start),
    case element(I - S + 1, Op) of
        0 -> sum(Lo, Hi, G, 0) rem 1000;
        1 -> best(Lo, Hi, G, 0);
        2 -> (3 * value(element(Lo, Dep), G) + value(element(Hi, Dep), G)) rem 1000
    end.

sum(E, Hi, _, Acc) when E > Hi -> Acc;
sum(E, Hi, G, Acc) -> sum(E + 1, Hi, G, Acc + value(element(E, G#g.dep), G)).

best(E, Hi, _, Acc) when E > Hi -> Acc;
best(E, Hi, G, Acc) -> best(E + 1, Hi, G, max(Acc, value(element(E, G#g.dep), G))).

batches(B, Batches, _, _, R, H, _) when B > Batches ->
    {R, H};
batches(B, Batches, Batch, Rng0, R0, H0, G) ->
    {Rng, Touched} = writes(Batch, B, Rng0, [], G),
    {H1, Size} = lists:foldl(fun(Src, {H, Sz}) ->
                                     case value(Src, G) =/= atomics:get(G#g.before, Src + 1) of
                                         true -> changed(Src, B, H, Sz, G);
                                         false -> {H, Sz}
                                     end
                             end, {H0, 0}, Touched),
    {R, H} = drain(Size, B, R0, H1, G),
    batches(B + 1, Batches, Batch, Rng, R, H, G).

writes(0, _, Rng, Touched, _) ->
    {Rng, Touched};
writes(K, B, Rng0, Touched0, #g{s = S, written = Written} = G) ->
    {Src, Rng1} = below(S, Rng0),
    {V, Rng} = below(1000, Rng1),
    Touched = case atomics:get(Written, Src + 1) of
                  B -> Touched0;
                  _ ->
                      atomics:put(Written, Src + 1, B),
                      atomics:put(G#g.before, Src + 1, value(Src, G)),
                      [Src | Touched0]
              end,
    atomics:put(G#g.values, Src + 1, V),
    writes(K - 1, B, Rng, Touched, G).

%% Adds a changed signal to the hash and queues its dependents: {H, Size}.
changed(I, B, H, Size, #g{rev_start = RevStart} = G) ->
    {(H + (I + 1) * (value(I, G) + 1)) rem ?P,
     queue(atomics:get(RevStart, I + 1) + 1, atomics:get(RevStart, I + 2), B, Size, G)}.

queue(E, Hi, _, Size, _) when E > Hi ->
    Size;
queue(E, Hi, B, Size, #g{rev = Rev, queued = Queued, heap = Heap} = G) ->
    D = atomics:get(Rev, E),
    case atomics:get(Queued, D + 1) of
        B ->
            queue(E + 1, Hi, B, Size, G);
        _ ->
            atomics:put(Queued, D + 1, B),
            sift_up(Size + 1, D, Heap),
            queue(E + 1, Hi, B, Size + 1, G)
    end.

drain(0, _, R, H, _) ->
    {R, H};
drain(Size0, B, R, H0, #g{heap = Heap} = G) ->
    I = atomics:get(Heap, 1),
    Size = Size0 - 1,
    sift_down(1, atomics:get(Heap, Size0), Size, Heap),
    V = eval(I, G),
    case value(I, G) of
        V ->
            drain(Size, B, R + 1, H0, G);
        _ ->
            atomics:put(G#g.values, I + 1, V),
            {H, Size1} = changed(I, B, H0, Size, G),
            drain(Size1, B, R + 1, H, G)
    end.

%% Places X at 1-based heap slot Pos or above.
sift_up(1, X, Heap) ->
    atomics:put(Heap, 1, X);
sift_up(Pos, X, Heap) ->
    Up = Pos div 2,
    case atomics:get(Heap, Up) of
        T when T =< X ->
            atomics:put(Heap, Pos, X);
        T ->
            atomics:put(Heap, Pos, T),
            sift_up(Up, X, Heap)
    end.

%% Places X at 1-based heap slot Pos or below, in a heap of Size slots.
sift_down(Pos, X, Size, Heap) ->
    C0 = 2 * Pos,
    if
        C0 > Size ->
            atomics:put(Heap, Pos, X);
        true ->
            {C, T} = smaller_child(C0, Size, Heap),
            if
                T >= X ->
                    atomics:put(Heap, Pos, X);
                true ->
                    atomics:put(Heap, Pos, T),
                    sift_down(C, X, Size, Heap)
            end
    end.

smaller_child(C, Size, Heap) ->
    L = atomics:get(Heap, C),
    case C < Size andalso atomics:get(Heap, C + 1) < L of
        true -> {C + 1, atomics:get(Heap, C + 1)};
        false -> {C, L}
    end.
