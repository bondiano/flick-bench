%% aoc2025-d08, idiomatic: pairs as {Distance, I, J} tuples sorted by
%% lists:sort/1, then a persistent union-find (path compression and union by
%% size) in two maps.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    Boxes = list_to_tuple([list_to_tuple([binary_to_integer(V) || V <- binary:split(Line, <<",">>, [global])])
                           || Line <- binary:split(Text, <<"\n">>, [global, trim_all])]),
    N = tuple_size(Boxes),
    Pairs = lists:sort([{distance(element(I, Boxes), element(J, Boxes)), I, J}
                        || I <- lists:seq(1, N), J <- lists:seq(I + 1, N)]),
    Parent = maps:from_list([{I, I} || I <- lists:seq(1, N)]),
    Size = maps:from_list([{I, 1} || I <- lists:seq(1, N)]),
    {Part1, {I, J}} = connect(Pairs, 0, N, {Parent, Size, N}, 0),
    Part2 = element(1, element(I, Boxes)) * element(1, element(J, Boxes)),
    io:format("~s~n", [io_lib:format("~b ~b", [Part1, Part2])]),
    erlang:halt(0).

distance({X1, Y1, Z1}, {X2, Y2, Z2}) ->
    (X1 - X2) * (X1 - X2) + (Y1 - Y2) * (Y1 - Y2) + (Z1 - Z2) * (Z1 - Z2).

%% Connects the pairs from the K-th on: part 1 and the pair of the last join.
connect([{_, I, J} | Rest], K, N, Circuits0, Part1) ->
    Part = case K of
               N -> top3(Circuits0);
               _ -> Part1
           end,
    case union(I, J, Circuits0) of
        {_, _, 1} -> {Part, {I, J}};
        Circuits -> connect(Rest, K + 1, N, Circuits, Part)
    end.

%% The root of I and the parents with I's path compressed.
find(I, Parent) ->
    case maps:get(I, Parent) of
        I -> {I, Parent};
        P ->
            {Root, Parent1} = find(P, Parent),
            {Root, Parent1#{I := Root}}
    end.

union(I, J, {Parent0, Size, Count}) ->
    {A, Parent1} = find(I, Parent0),
    {B, Parent2} = find(J, Parent1),
    case A =:= B of
        true ->
            {Parent2, Size, Count};
        false ->
            #{A := SA, B := SB} = Size,
            {Big, Small} = if SA >= SB -> {A, B}; true -> {B, A} end,
            {Parent2#{Small := Big}, Size#{Big := SA + SB}, Count - 1}
    end.

%% The product of the sizes of the three largest circuits.
top3({Parent, Size, _}) ->
    [A, B, C | _] = lists:reverse(lists:sort([maps:get(I, Size) || I := P <- Parent, I =:= P])),
    A * B * C.
