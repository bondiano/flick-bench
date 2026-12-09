%% aoc2024-d23, idiomatic: a map from each name (a binary) to the set of its
%% neighbours' names; Bron–Kerbosch over sets of names.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    Links = [list_to_tuple(lists:sort(binary:split(Line, <<"-">>)))
             || Line <- binary:split(Text, <<"\n">>, [global, trim_all])],
    Graph = lists:foldl(fun({A, B}, G) -> link(B, A, link(A, B, G)) end, #{}, Links),
    Triangles = lists:sum([triangles(Graph, A, B) || {A, B} <- Links]),
    Everyone = sets:from_list(maps:keys(Graph), [{version, 2}]),
    Best = lists:sort(bron_kerbosch(Graph, [], Everyone, sets:new([{version, 2}]), [])),
    {Checksum, _} = lists:foldl(fun(Name, {H, I}) -> {H + I * code(Name), I + 1} end, {0, 1}, Best),
    io:format("~s~n", [io_lib:format("~b ~b ~b", [Triangles, length(Best), Checksum])]),
    erlang:halt(0).

link(A, B, Graph) ->
    maps:update_with(A, fun(S) -> sets:add_element(B, S) end,
                     sets:from_list([B], [{version, 2}]), Graph).

%% The triangles over the link A < B with a third name C > B, counted when
%% a name starts with t.
triangles(Graph, A, B) ->
    T = starts_t(A) orelse starts_t(B),
    Common = sets:intersection(maps:get(A, Graph), maps:get(B, Graph)),
    length([C || C <- sets:to_list(Common), C > B, T orelse starts_t(C)]).

starts_t(<<$t, _/binary>>) -> true;
starts_t(_) -> false.

%% The larger of Best and the largest maximal clique that extends R with
%% members of P and none of X.
bron_kerbosch(Graph, R, P, X, Best) ->
    case sets:is_empty(P) of
        true ->
            case sets:is_empty(X) andalso length(R) > length(Best) of
                true -> R;
                false -> Best
            end;
        false ->
            {Pivot, _} = sets:fold(
                           fun(U, {V, N}) ->
                                   C = sets:size(sets:intersection(P, maps:get(U, Graph))),
                                   if C > N -> {U, C}; true -> {V, N} end
                           end, {none, -1}, sets:union(P, X)),
            Candidates = sets:subtract(P, maps:get(Pivot, Graph)),
            {_, _, Found} = sets:fold(
                              fun(V, {P1, X1, B1}) ->
                                      Near = maps:get(V, Graph),
                                      B2 = bron_kerbosch(Graph, [V | R], sets:intersection(P1, Near),
                                                         sets:intersection(X1, Near), B1),
                                      {sets:del_element(V, P1), sets:add_element(V, X1), B2}
                              end, {P, X, Best}, Candidates),
            Found
    end.

code(<<A, B>>) -> 26 * (A - $a) + (B - $a).
