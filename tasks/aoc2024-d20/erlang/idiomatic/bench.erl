%% aoc2024-d20, idiomatic: the grid as a map from {X, Y} to its character, a
%% map from track cells to their distance from the start, and a scan of the
%% diamond around every track cell.
-module(bench).
-export([main/1]).

-define(MIN_SAVING, 100).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    Lines = binary:split(Text, <<"\n">>, [global, trim_all]),
    Grid = maps:from_list([{{X, Y}, C}
                           || {Y, Line} <- lists:enumerate(0, Lines),
                              {X, C} <- lists:enumerate(0, binary_to_list(Line))]),
    [Start] = [Pos || Pos := $S <- Grid],
    [End] = [Pos || Pos := $E <- Grid],
    Dist = walk(Grid, End, Start, Start, 0, #{}),
    io:format("~b ~b~n", [shortcuts(Dist, 2), shortcuts(Dist, 20)]),
    erlang:halt(0).

%% The distance of every track cell, by one walk from Cur (at distance D,
%% reached from Prev) to End.
walk(_, End, _, End, D, Dist) ->
    Dist#{End => D};
walk(Grid, End, Prev, {X, Y} = Cur, D, Dist) ->
    [Next] = [P || P <- [{X + 1, Y}, {X, Y + 1}, {X - 1, Y}, {X, Y - 1}],
                   P =/= Prev, maps:get(P, Grid) =/= $#],
    walk(Grid, End, Cur, Next, D + 1, Dist#{Cur => D}).

%% The number of shortcuts of at most R steps that save at least
%% ?MIN_SAVING steps.
shortcuts(Dist, R) ->
    maps:fold(
      fun({X, Y}, From, Count) ->
              Count + length([1 || DY <- lists:seq(-R, R),
                                   Rest <- [R - abs(DY)],
                                   DX <- lists:seq(-Rest, Rest),
                                   To <- [maps:get({X + DX, Y + DY}, Dist, none)],
                                   is_integer(To),
                                   To - From - abs(DX) - abs(DY) >= ?MIN_SAVING])
      end, 0, Dist).
