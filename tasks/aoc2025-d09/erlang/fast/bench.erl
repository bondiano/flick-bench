%% aoc2025-d09, fast: sorted coordinate tuples searched by bisection, the
%% vertical edges sorted by column once, one atomics array of row flags
%% (stamped with the row number, so never cleared) and one of prefix sums
%% indexed by J * (W + 1) + I.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Data} = file:read_file(Path),
    Red = parse(Data, 0, 0, []),
    PX = list_to_tuple([X || {X, _} <- Red]),
    PY = list_to_tuple([Y || {_, Y} <- Red]),
    XT = compress(PX),
    YT = compress(PY),
    Edges = lists:sort([{index(XT, X), min(Y1, Y2), max(Y1, Y2)}
                        || {{X, Y1}, {X, Y2}} <- lists:zip(Red, tl(Red) ++ [hd(Red)])]),
    W = tuple_size(XT),
    H = tuple_size(YT),
    Stride = W + 1,
    Flags = atomics:new(W, []),
    Sums = atomics:new((H + 1) * Stride, []),
    rows(1, H, YT, Edges, Flags, Sums, W),
    N = tuple_size(PX),
    PC = list_to_tuple([index(XT, X) || X <- tuple_to_list(PX)]),
    PR = list_to_tuple([index(YT, Y) || Y <- tuple_to_list(PY)]),
    {Part1, Part2} = outer(1, N, {PX, PY, PC, PR, Sums, Stride}, 0, 0),
    io:format("~b ~b~n", [Part1, Part2]),
    erlang:halt(0).

%% The tiles {X, Y} of the lines "x,y\n", in order.
parse(<<C, Rest/binary>>, X, V, Acc) when C >= $0, C =< $9 -> parse(Rest, X, V * 10 + C - $0, Acc);
parse(<<$,, Rest/binary>>, _, V, Acc) -> parse(Rest, V, 0, Acc);
parse(<<$\n, Rest/binary>>, X, V, Acc) -> parse(Rest, 0, 0, [{X, V} | Acc]);
parse(<<_, Rest/binary>>, X, V, Acc) -> parse(Rest, X, V, Acc);
parse(<<>>, _, _, Acc) -> lists:reverse(Acc).

%% The sorted distinct values C and C + 1 of the coordinates C, as a tuple.
compress(Coords) ->
    list_to_tuple(lists:usort(lists:append([[C, C + 1] || C <- tuple_to_list(Coords)]))).

%% The 0-based position of V in the sorted tuple T, which holds it.
index(T, V) -> search(T, V, 1, tuple_size(T) + 1) - 1.

search(T, V, Lo, Hi) when Hi - Lo > 1 ->
    Mid = (Lo + Hi) div 2,
    case element(Mid, T) =< V of
        true -> search(T, V, Mid, Hi);
        false -> search(T, V, Lo, Mid)
    end;
search(_, _, Lo, _) -> Lo.

%% Fills the prefix sums of rows 1..H. A tile of row Y is inside when it is in
%% the closure of an inside run of the line just above the row or of the line
%% just below it.
rows(J, H, _, _, _, _, _) when J > H -> ok;
rows(J, H, YT, Edges, Flags, Sums, W) ->
    Y = element(J, YT),
    mark(Edges, Flags, Y, J, -1),
    mark(Edges, Flags, Y - 1, J, -1),
    accumulate(0, W, Flags, Sums, J, (J - 1) * (W + 1), J * (W + 1), 0),
    rows(J + 1, H, YT, Edges, Flags, Sums, W).

%% Stamps the flags of the closed runs that the edges crossing the line
%% between rows T and T + 1 cut from it.
mark([{C, Lo, Hi} | Rest], Flags, T, Stamp, Start) when Lo =< T, T < Hi ->
    case Start < 0 of
        true -> mark(Rest, Flags, T, Stamp, C);
        false ->
            fill(Flags, Start, C, Stamp),
            mark(Rest, Flags, T, Stamp, -1)
    end;
mark([_ | Rest], Flags, T, Stamp, Start) -> mark(Rest, Flags, T, Stamp, Start);
mark([], _, _, _, _) -> ok.

fill(_, I, Last, _) when I > Last -> ok;
fill(Flags, I, Last, Stamp) ->
    atomics:put(Flags, I + 1, Stamp),
    fill(Flags, I + 1, Last, Stamp).

accumulate(I, W, _, _, _, _, _, _) when I >= W -> ok;
accumulate(I, W, Flags, Sums, Stamp, Prev, Base, Acc0) ->
    Acc = case atomics:get(Flags, I + 1) of
              Stamp -> Acc0 + 1;
              _ -> Acc0
          end,
    atomics:put(Sums, Base + I + 2, atomics:get(Sums, Prev + I + 2) + Acc),
    accumulate(I + 1, W, Flags, Sums, Stamp, Prev, Base, Acc).

outer(A, N, _, P1, P2) when A > N -> {P1, P2};
outer(A, N, G, P1, P2) ->
    {PX, PY, PC, PR, _, _} = G,
    {Q1, Q2} = inner(A + 1, N, G, element(A, PX), element(A, PY),
                     element(A, PC), element(A, PR), P1, P2),
    outer(A + 1, N, G, Q1, Q2).

inner(B, N, _, _, _, _, _, P1, P2) when B > N -> {P1, P2};
inner(B, N, {PX, PY, PC, PR, Sums, Stride} = G, AX, AY, AC, AR, P1, P2) ->
    Area = (abs(AX - element(B, PX)) + 1) * (abs(AY - element(B, PY)) + 1),
    BC = element(B, PC),
    BR = element(B, PR),
    C0 = min(AC, BC),
    C1 = max(AC, BC) + 1,
    R0 = min(AR, BR),
    R1 = max(AR, BR) + 1,
    Lo = R0 * Stride + 1,
    Hi = R1 * Stride + 1,
    Count = atomics:get(Sums, Hi + C1) - atomics:get(Sums, Lo + C1)
        - atomics:get(Sums, Hi + C0) + atomics:get(Sums, Lo + C0),
    Q2 = case Count =:= (C1 - C0) * (R1 - R0) andalso Area > P2 of
             true -> Area;
             false -> P2
         end,
    inner(B + 1, N, G, AX, AY, AC, AR, max(P1, Area), Q2).
