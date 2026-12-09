%% aoc2025-d09, idiomatic: compressed coordinates with a map from coordinate
%% to index, cell flags and prefix sums as lists of rows (the sums turned into
%% tuples for lookups), and every pair of red tiles.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    Red = [list_to_tuple([binary_to_integer(V) || V <- binary:split(Line, <<",">>)])
           || Line <- binary:split(Text, <<"\n">>, [global, trim_all])],
    {Xs, XIndex} = compress([X || {X, _} <- Red]),
    {Ys, YIndex} = compress([Y || {_, Y} <- Red]),
    %% vertical edges {X, Lo, Hi}: consecutive tiles in one column
    Edges = [{X, min(Y1, Y2), max(Y1, Y2)}
             || {{X, Y1}, {X, Y2}} <- lists:zip(Red, tl(Red) ++ [hd(Red)])],
    W = length(Xs),
    Inside = [row(Edges, XIndex, W, Y) || Y <- Ys],
    Zero = lists:duplicate(W + 1, 0),
    Sums = list_to_tuple([list_to_tuple(R) || R <- [Zero | prefix(Inside, Zero)]]),
    Tiles = [{X, Y, maps:get(X, XIndex), maps:get(Y, YIndex)} || {X, Y} <- Red],
    {Part1, Part2} = pairs(Tiles, Sums, {0, 0}),
    io:format("~b ~b~n", [Part1, Part2]),
    erlang:halt(0).

%% The sorted distinct values C and C + 1 of the coordinates C, and the index
%% of each: compressed cell I is the tile range from the I-th value to the
%% next one, exclusive.
compress(Coords) ->
    Values = lists:usort(lists:append([[C, C + 1] || C <- Coords])),
    {Values, maps:from_list(lists:zip(Values, lists:seq(0, length(Values) - 1)))}.

%% The flags of the cells of row Y: a cell is in the polygon when it lies in
%% the closure of an inside run of the line just above the row or of the line
%% just below it.
row(Edges, XIndex, W, Y) ->
    Runs = runs(lists:sort([X || {X, Lo, Hi} <- Edges, Lo =< Y, Y < Hi]), XIndex)
        ++ runs(lists:sort([X || {X, Lo, Hi} <- Edges, Lo < Y, Y =< Hi]), XIndex),
    [lists:any(fun({A, B}) -> A =< I andalso I =< B end, Runs) || I <- lists:seq(0, W - 1)].

%% The closed runs of compressed columns between the 1st and 2nd, 3rd and
%% 4th, ... of the sorted crossing columns.
runs([A, B | Rest], XIndex) -> [{maps:get(A, XIndex), maps:get(B, XIndex)} | runs(Rest, XIndex)];
runs(_, _) -> [].

%% The prefix-sum rows after Prev: element I of a row is the number of cells
%% in the polygon in the rows above it and columns before I.
prefix([], _) -> [];
prefix([Flags | Rest], Prev) ->
    {Running, _} = lists:mapfoldl(fun(true, S) -> {S + 1, S + 1};
                                     (false, S) -> {S, S}
                                  end, 0, Flags),
    Next = lists:zipwith(fun(A, B) -> A + B end, Prev, [0 | Running]),
    [Next | prefix(Rest, Next)].

at(Sums, R, C) -> element(C + 1, element(R + 1, Sums)).

pairs([], _, Best) -> Best;
pairs([A | Rest], Sums, Best) ->
    pairs(Rest, Sums, lists:foldl(fun(B, Acc) -> pair(A, B, Sums, Acc) end, Best, Rest)).

pair({AX, AY, AC, AR}, {BX, BY, BC, BR}, Sums, {P1, P2}) ->
    Area = (abs(AX - BX) + 1) * (abs(AY - BY) + 1),
    {C0, C1} = {min(AC, BC), max(AC, BC) + 1},
    {R0, R1} = {min(AR, BR), max(AR, BR) + 1},
    Count = at(Sums, R1, C1) - at(Sums, R0, C1) - at(Sums, R1, C0) + at(Sums, R0, C0),
    case Count =:= (C1 - C0) * (R1 - R0) of
        true -> {max(P1, Area), max(P2, Area)};
        false -> {max(P1, Area), P2}
    end.
