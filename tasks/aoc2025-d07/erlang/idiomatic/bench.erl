%% aoc2025-d07, idiomatic: a map from beam column to its number of paths,
%% rebuilt for every row.
-module(bench).
-export([main/1]).

-define(P, 1000003).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [First | Rows] = binary:split(Text, <<"\n">>, [global, trim_all]),
    {Start, 1} = binary:match(First, <<"S">>),
    {Hit, Beams} = lists:foldl(fun down/2, {0, #{Start => 1}}, Rows),
    Total = maps:fold(fun(_, Paths, T) -> (T + Paths) rem ?P end, 0, Beams),
    io:format("~s~n", [io_lib:format("~b ~b", [Hit, Total])]),
    erlang:halt(0).

%% Moves every beam down into Row, counting the splitters it hits.
down(Row, {Hit, Beams}) ->
    maps:fold(fun(X, Paths, {H, Next}) ->
                      case binary:at(Row, X) of
                          $^ -> {H + 1, add(X + 1, Paths, add(X - 1, Paths, Next))};
                          _ -> {H, add(X, Paths, Next)}
                      end
              end, {Hit, #{}}, Beams).

add(X, Paths, Beams) ->
    maps:update_with(X, fun(N) -> (N + Paths) rem ?P end, Paths, Beams).
