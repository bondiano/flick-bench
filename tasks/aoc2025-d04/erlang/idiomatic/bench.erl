%% aoc2025-d04, idiomatic: a set of roll positions, a map of neighbour counts
%% and a queue.
-module(bench).
-export([main/1]).

-define(OFFSETS, [{-1, -1}, {0, -1}, {1, -1}, {-1, 0}, {1, 0}, {-1, 1}, {0, 1}, {1, 1}]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    Lines = binary:split(Text, <<"\n">>, [global, trim_all]),
    Rolls = sets:from_list([{X, Y}
                            || {Y, Line} <- lists:enumerate(0, Lines),
                               {X, $@} <- lists:enumerate(0, binary_to_list(Line))],
                           [{version, 2}]),
    Counts = maps:from_list([{P, length(near(Rolls, P))} || P <- sets:to_list(Rolls)]),
    Accessible = [P || P := C <- Counts, C < 4],
    Removed = drain(queue:from_list(Accessible), Rolls, Counts, 0),
    io:format("~s~n", [io_lib:format("~b ~b", [length(Accessible), Removed])]),
    erlang:halt(0).

%% The rolls around {X, Y}.
near(Rolls, {X, Y}) ->
    [N || {DX, DY} <- ?OFFSETS, N <- [{X + DX, Y + DY}], sets:is_element(N, Rolls)].

%% Removes the rolls in the queue and those that become accessible; returns
%% Removed plus their number.
drain(Queue, Rolls, Counts, Removed) ->
    case queue:out(Queue) of
        {empty, _} ->
            Removed;
        {{value, P}, Rest} ->
            Left = sets:del_element(P, Rolls),
            {Counts1, Queue1} =
                lists:foldl(fun(N, {Cs, Q}) ->
                                    C = maps:get(N, Cs) - 1,
                                    Q1 = case C of
                                             3 -> queue:in(N, Q);
                                             _ -> Q
                                         end,
                                    {Cs#{N := C}, Q1}
                            end, {Counts, Rest}, near(Left, P)),
            drain(Queue1, Left, Counts1, Removed + 1)
    end.
