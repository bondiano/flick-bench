%% aoc2024-d12, idiomatic: the grid as a map from {X, Y} to its letter, a set
%% of visited positions and a flood fill with a list as the stack.
-module(bench).
-export([main/1]).

-define(NEIGHBOURS, [{0, -1}, {1, 0}, {0, 1}, {-1, 0}]).
-define(DIAGONALS, [{1, -1}, {1, 1}, {-1, 1}, {-1, -1}]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    Lines = binary:split(Text, <<"\n">>, [global, trim_all]),
    Cells = [{{X, Y}, C}
             || {Y, Line} <- lists:enumerate(0, Lines),
                {X, C} <- lists:enumerate(0, binary_to_list(Line))],
    Grid = maps:from_list(Cells),
    {Price, Discounted, _} =
        lists:foldl(
          fun({Pos, Letter}, {P, D, Visited}) ->
                  case sets:is_element(Pos, Visited) of
                      true ->
                          {P, D, Visited};
                      false ->
                          {Area, Perimeter, Sides, Visited1} =
                              fill(Grid, Letter, [Pos], sets:add_element(Pos, Visited), 0, 0, 0),
                          {P + Area * Perimeter, D + Area * Sides, Visited1}
                  end
          end, {0, 0, sets:new([{version, 2}])}, Cells),
    io:format("~s~n", [io_lib:format("~b ~b", [Price, Discounted])]),
    erlang:halt(0).

%% Pops cells of the region with letter Letter until the stack is empty.
fill(_Grid, _Letter, [], Visited, Area, Perimeter, Sides) ->
    {Area, Perimeter, Sides, Visited};
fill(Grid, Letter, [{X, Y} = Pos | Stack], Visited, Area, Perimeter, Sides) ->
    Same = [N || {DX, DY} <- ?NEIGHBOURS,
                 N <- [{X + DX, Y + DY}],
                 maps:get(N, Grid, none) =:= Letter],
    New = [N || N <- Same, not sets:is_element(N, Visited)],
    Visited1 = lists:foldl(fun sets:add_element/2, Visited, New),
    fill(Grid, Letter, New ++ Stack, Visited1, Area + 1,
         Perimeter + 4 - length(Same), Sides + corners(Grid, Letter, Pos)).

%% Corners of the region on cell {X, Y}: outer when both sides towards a
%% diagonal leave the region, inner when both stay in it but the diagonal
%% cell does not.
corners(Grid, Letter, {X, Y}) ->
    In = fun(P) -> maps:get(P, Grid, none) =:= Letter end,
    length([D || {DX, DY} = D <- ?DIAGONALS,
                 begin
                     Side = In({X + DX, Y}),
                     Other = In({X, Y + DY}),
                     (not Side andalso not Other)
                         orelse (Side andalso Other andalso not In({X + DX, Y + DY}))
                 end]).
