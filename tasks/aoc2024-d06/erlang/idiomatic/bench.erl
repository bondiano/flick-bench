%% aoc2024-d06, idiomatic: the grid as a map from {X, Y} to its character,
%% sets of positions and {position, direction} states.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    Lines = binary:split(Text, <<"\n">>, [global, trim_all]),
    Grid = maps:from_list([{{X, Y}, C}
                           || {Y, Line} <- lists:enumerate(0, Lines),
                              {X, C} <- lists:enumerate(0, binary_to_list(Line))]),
    [Start] = [Pos || Pos := $^ <- Grid],
    {ok, Visited} = walk(Grid, Start, none),
    Loops = sets:fold(fun(Cell, N) when Cell =/= Start ->
                              case walk(Grid, Start, Cell) of
                                  loop -> N + 1;
                                  {ok, _} -> N
                              end;
                         (_, N) -> N
                      end, 0, Visited),
    io:format("~s~n", [io_lib:format("~b ~b", [sets:size(Visited), Loops])]),
    erlang:halt(0).

%% {ok, Visited} when the walk leaves the grid, loop when it repeats a state.
walk(Grid, Start, Extra) ->
    walk(Grid, Start, up, Extra, sets:new([{version, 2}]), sets:new([{version, 2}])).

walk(Grid, Pos, Dir, Extra, Visited0, States) ->
    Visited = sets:add_element(Pos, Visited0),
    case sets:is_element({Pos, Dir}, States) of
        true ->
            loop;
        false ->
            States1 = sets:add_element({Pos, Dir}, States),
            Next = step(Pos, Dir),
            case maps:get(Next, Grid, outside) of
                outside -> {ok, Visited};
                $# -> walk(Grid, Pos, turn(Dir), Extra, Visited, States1);
                _ when Next =:= Extra -> walk(Grid, Pos, turn(Dir), Extra, Visited, States1);
                _ -> walk(Grid, Next, Dir, Extra, Visited, States1)
            end
    end.

step({X, Y}, up) -> {X, Y - 1};
step({X, Y}, right) -> {X + 1, Y};
step({X, Y}, down) -> {X, Y + 1};
step({X, Y}, left) -> {X - 1, Y}.

turn(up) -> right;
turn(right) -> down;
turn(down) -> left;
turn(left) -> up.
