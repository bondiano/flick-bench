%% aoc2024-d16, idiomatic: a gb_sets ordered set of {Cost, State} as the
%% priority queue, maps of {X, Y, Dir} states to costs and the grid as a map
%% from {X, Y} to its character.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    Lines = binary:split(Text, <<"\n">>, [global, trim_all]),
    Grid = maps:from_list([{{X, Y}, C}
                           || {Y, Line} <- lists:enumerate(0, Lines),
                              {X, C} <- lists:enumerate(0, binary_to_list(Line))]),
    [{SX, SY}] = [Pos || Pos := $S <- Grid],
    [{EX, EY}] = [Pos || Pos := $E <- Grid],
    Forward = search(Grid, [{SX, SY, 0}], 1),
    Ends = [{EX, EY, Dir} || Dir <- lists:seq(0, 3)],
    Backward = search(Grid, Ends, -1),
    %% A number sorts before any atom, so a missing state never wins.
    Best = lists:min([maps:get(S, Forward, unseen) || S <- Ends]),
    %% A state the backward search never reached gets a cost above Best.
    Tiles = sets:from_list([{X, Y} || {X, Y, Dir} := F <- Forward,
                                      F + maps:get({X, Y, Dir}, Backward, Best + 1) =:= Best],
                           [{version, 2}]),
    io:format("~s~n", [io_lib:format("~b ~b", [Best, sets:size(Tiles)])]),
    erlang:halt(0).

%% The cheapest cost of every reachable state from Seeds; Sign is 1 for steps
%% forward and -1 for steps backward.
search(Grid, Seeds, Sign) ->
    loop(Grid, Sign, gb_sets:from_list([{0, S} || S <- Seeds]), maps:from_keys(Seeds, 0)).

loop(Grid, Sign, Queue0, Dist) ->
    case gb_sets:is_empty(Queue0) of
        true ->
            Dist;
        false ->
            {{Cost, {X, Y, Dir} = S}, Queue} = gb_sets:take_smallest(Queue0),
            case Cost > maps:get(S, Dist) of
                true ->
                    loop(Grid, Sign, Queue, Dist);
                false ->
                    {DX, DY} = step(Dir),
                    {NX, NY} = {X + Sign * DX, Y + Sign * DY},
                    Turns = [{{X, Y, (Dir + 1) rem 4}, Cost + 1000},
                             {{X, Y, (Dir + 3) rem 4}, Cost + 1000}],
                    Moves = case maps:get({NX, NY}, Grid) of
                                $# -> Turns;
                                _ -> [{{NX, NY, Dir}, Cost + 1} | Turns]
                            end,
                    {Queue1, Dist1} = lists:foldl(fun relax/2, {Queue, Dist}, Moves),
                    loop(Grid, Sign, Queue1, Dist1)
            end
    end.

%% A number sorts before any atom, so an unseen state always improves.
relax({S, Cost}, {Queue, Dist} = Acc) ->
    case Cost < maps:get(S, Dist, unseen) of
        true -> {gb_sets:add({Cost, S}, Queue), Dist#{S => Cost}};
        false -> Acc
    end.

%% East, south, west, north: turning right adds 1.
step(0) -> {1, 0};
step(1) -> {0, 1};
step(2) -> {-1, 0};
step(3) -> {0, -1}.
