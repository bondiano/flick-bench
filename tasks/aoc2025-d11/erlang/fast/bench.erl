%% aoc2025-d11, fast: names packed to 0..17575, outputs in compressed sparse
%% rows, Kahn's queue and path counts in flat atomics arrays (index code + 1).
-module(bench).
-export([main/1]).

-define(P, 1000003).
-define(CODES, 17576).
-define(CODE(A, B, C), (((A - $a) * 26 + (B - $a)) * 26 + (C - $a))).

main([Path | _]) ->
    {ok, Bin} = file:read_file(Path),
    Start = atomics:new(?CODES + 1, []),
    Indeg = atomics:new(?CODES, []),
    %% first pass: out-degrees and in-degrees; a line is `abc: def ghi\n`
    Sources = count(Bin, Start, Indeg, []),
    lists:foldl(fun(C, Sum) -> S = Sum + atomics:get(Start, C + 1),
                               atomics:put(Start, C + 1, S), S end,
                0, lists:seq(0, ?CODES)),
    %% Start holds the end of each row; the second pass fills rows from their ends
    Targets = atomics:new(max(1, atomics:get(Start, ?CODES + 1)), []),
    fill(Bin, Start, Targets),
    %% Kahn: every device with a line or as a target; out has no line but is a target
    Order = atomics:new(length(Sources) + 1, []),
    Tail0 = lists:foldl(fun(S, T) ->
                                case atomics:get(Indeg, S + 1) of
                                    0 -> atomics:put(Order, T + 1, S), T + 1;
                                    _ -> T
                                end
                        end, 0, Sources),
    Tail = kahn(0, Tail0, Order, Start, Targets, Indeg),
    Paths = atomics:new(?CODES, []),
    States = atomics:new(?CODES * 4, []),
    atomics:put(Paths, ?CODE($y, $o, $u) + 1, 1),
    atomics:put(States, ?CODE($s, $v, $r) * 4 + 1, 1),
    count_paths(0, Tail, Order, Start, Targets, Paths, States),
    Out = ?CODE($o, $u, $t),
    io:format("~s~n", [io_lib:format("~b ~b", [atomics:get(Paths, Out + 1),
                                                atomics:get(States, Out * 4 + 4)])]),
    erlang:halt(0).

%% Start[c] counts the outputs of c, Indeg[c] its inputs; returns the sources.
count(<<A, B, C, $:, Rest/binary>>, Start, Indeg, Sources) ->
    From = ?CODE(A, B, C),
    count_outs(Rest, From, Start, Indeg, [From | Sources]);
count(<<>>, _, _, Sources) ->
    lists:reverse(Sources).

count_outs(<<$\s, A, B, C, Rest/binary>>, From, Start, Indeg, Sources) ->
    atomics:add(Start, From + 1, 1),
    atomics:add(Indeg, ?CODE(A, B, C) + 1, 1),
    count_outs(Rest, From, Start, Indeg, Sources);
count_outs(<<$\n, Rest/binary>>, _, Start, Indeg, Sources) ->
    count(Rest, Start, Indeg, Sources).

fill(<<A, B, C, $:, Rest/binary>>, Start, Targets) ->
    fill_outs(Rest, ?CODE(A, B, C), Start, Targets);
fill(<<>>, _, _) ->
    ok.

fill_outs(<<$\s, A, B, C, Rest/binary>>, From, Start, Targets) ->
    Slot = atomics:sub_get(Start, From + 1, 1),
    atomics:put(Targets, Slot + 1, ?CODE(A, B, C)),
    fill_outs(Rest, From, Start, Targets);
fill_outs(<<$\n, Rest/binary>>, _, Start, Targets) ->
    fill(Rest, Start, Targets).

%% Row u spans Start[u] .. Start[u + 1] (0-based slots of Targets).
kahn(Head, Tail, _, _, _, _) when Head =:= Tail ->
    Tail;
kahn(Head, Tail, Order, Start, Targets, Indeg) ->
    U = atomics:get(Order, Head + 1),
    Tail2 = release(atomics:get(Start, U + 1), atomics:get(Start, U + 2), Tail, Order, Targets, Indeg),
    kahn(Head + 1, Tail2, Order, Start, Targets, Indeg).

release(I, Stop, Tail, _, _, _) when I =:= Stop ->
    Tail;
release(I, Stop, Tail, Order, Targets, Indeg) ->
    V = atomics:get(Targets, I + 1),
    case atomics:sub_get(Indeg, V + 1, 1) of
        0 -> atomics:put(Order, Tail + 1, V),
             release(I + 1, Stop, Tail + 1, Order, Targets, Indeg);
        _ -> release(I + 1, Stop, Tail, Order, Targets, Indeg)
    end.

count_paths(K, N, _, _, _, _, _) when K =:= N ->
    ok;
count_paths(K, N, Order, Start, Targets, Paths, States) ->
    U = atomics:get(Order, K + 1),
    Here = atomics:get(Paths, U + 1),
    From = [atomics:get(States, U * 4 + S + 1) || S <- [0, 1, 2, 3]],
    push(atomics:get(Start, U + 1), atomics:get(Start, U + 2), Here, From, Targets, Paths, States),
    count_paths(K + 1, N, Order, Start, Targets, Paths, States).

push(I, Stop, _, _, _, _, _) when I =:= Stop ->
    ok;
push(I, Stop, Here, From, Targets, Paths, States) ->
    V = atomics:get(Targets, I + 1),
    add(Paths, V + 1, Here),
    Bit = case V of
              ?CODE($d, $a, $c) -> 1;
              ?CODE($f, $f, $t) -> 2;
              _ -> 0
          end,
    lists:foldl(fun(Count, Seen) -> add(States, V * 4 + (Seen bor Bit) + 1, Count), Seen + 1 end,
                0, From),
    push(I + 1, Stop, Here, From, Targets, Paths, States).

add(Array, I, N) ->
    atomics:put(Array, I, (atomics:get(Array, I) + N) rem ?P).
