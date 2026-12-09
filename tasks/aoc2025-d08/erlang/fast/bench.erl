%% aoc2025-d08, fast: every pair packed into one integer key
%% (Distance bsl 22 bor I bsl 11 bor J, a small integer below 2^57) in one
%% list sorted by lists:sort/1; atomics arrays as flat parent and size arrays.
-module(bench).
-export([main/1]).

-define(BITS, 11).
-define(MASK, 2047).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    Coords = list_to_tuple(parse(Text, 0, [])),
    N = tuple_size(Coords) div 3,
    true = N =< 1 bsl ?BITS,
    Keys = lists:sort(keys(Coords, N, 0, [])),
    Parent = atomics:new(N, [{signed, false}]),
    Size = atomics:new(N, [{signed, false}]),
    [begin atomics:put(Parent, I + 1, I), atomics:put(Size, I + 1, 1) end
     || I <- lists:seq(0, N - 1)],
    {Part1, I, J} = connect(Keys, 0, N, Parent, Size, N, 0),
    Part2 = element(3 * I + 1, Coords) * element(3 * J + 1, Coords),
    io:format("~s~n", [io_lib:format("~b ~b", [Part1, Part2])]),
    erlang:halt(0).

parse(<<C, Rest/binary>>, V, Acc) when C >= $0, C =< $9 ->
    parse(Rest, V * 10 + C - $0, Acc);
parse(<<_, Rest/binary>>, V, Acc) ->
    parse(Rest, 0, [V | Acc]);
parse(<<>>, _, Acc) ->
    lists:reverse(Acc).

%% The keys of the pairs (I, J) for I from I0 on, in front of Acc.
keys(_, N, I, Acc) when I >= N ->
    Acc;
keys(Coords, N, I, Acc) ->
    X = element(3 * I + 1, Coords),
    Y = element(3 * I + 2, Coords),
    Z = element(3 * I + 3, Coords),
    keys(Coords, N, I + 1, row(Coords, N, I bsl ?BITS, X, Y, Z, I + 1, Acc)).

row(_, N, _, _, _, _, J, Acc) when J >= N ->
    Acc;
row(Coords, N, Tag, X, Y, Z, J, Acc) ->
    DX = X - element(3 * J + 1, Coords),
    DY = Y - element(3 * J + 2, Coords),
    DZ = Z - element(3 * J + 3, Coords),
    Key = ((DX * DX + DY * DY + DZ * DZ) bsl (2 * ?BITS)) bor Tag bor J,
    row(Coords, N, Tag, X, Y, Z, J + 1, [Key | Acc]).

find(Parent, I) ->
    Root = root(Parent, I),
    compress(Parent, I, Root),
    Root.

root(Parent, I) ->
    case atomics:get(Parent, I + 1) of
        I -> I;
        P -> root(Parent, P)
    end.

compress(_, Root, Root) ->
    ok;
compress(Parent, I, Root) ->
    Next = atomics:get(Parent, I + 1),
    atomics:put(Parent, I + 1, Root),
    compress(Parent, Next, Root).

%% Connects the keys from the K-th on: part 1 and the pair of the last join.
connect([Key | Rest], K, N, Parent, Size, Circuits, Part1) ->
    Part = case K of
               N -> top3(Size, Parent, N - 1, 0, 0, 0);
               _ -> Part1
           end,
    I = (Key bsr ?BITS) band ?MASK,
    J = Key band ?MASK,
    case {find(Parent, I), find(Parent, J)} of
        {A, A} ->
            connect(Rest, K + 1, N, Parent, Size, Circuits, Part);
        {A, B} ->
            SA = atomics:get(Size, A + 1),
            SB = atomics:get(Size, B + 1),
            {Big, Small} = if SA >= SB -> {A, B}; true -> {B, A} end,
            atomics:put(Parent, Small + 1, Big),
            atomics:put(Size, Big + 1, SA + SB),
            case Circuits - 1 of
                1 -> {Part, I, J};
                C -> connect(Rest, K + 1, N, Parent, Size, C, Part)
            end
    end.

%% The product of the three largest sizes of the roots 0..R.
top3(_, _, R, T1, T2, T3) when R < 0 ->
    T1 * T2 * T3;
top3(Size, Parent, R, T1, T2, T3) ->
    case atomics:get(Parent, R + 1) of
        R ->
            S = atomics:get(Size, R + 1),
            if
                S > T1 -> top3(Size, Parent, R - 1, S, T1, T2);
                S > T2 -> top3(Size, Parent, R - 1, T1, S, T2);
                S > T3 -> top3(Size, Parent, R - 1, T1, T2, S);
                true -> top3(Size, Parent, R - 1, T1, T2, T3)
            end;
        _ ->
            top3(Size, Parent, R - 1, T1, T2, T3)
    end.
