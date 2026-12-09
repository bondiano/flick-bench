%% aoc2025-d05, idiomatic: {Start, End} tuples sorted with lists:sort, merged
%% into disjoint ranges, and a binary search per id over a tuple of them.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Head, Tail] = binary:split(Text, <<"\n\n">>),
    Ranges = [{binary_to_integer(A), binary_to_integer(B)}
              || Line <- binary:split(Head, <<"\n">>, [global]),
                 [A, B] <- [binary:split(Line, <<"-">>)]],
    Merged = list_to_tuple(merge(lists:sort(Ranges), [])),
    Ids = [binary_to_integer(L) || L <- binary:split(Tail, <<"\n">>, [global, trim_all])],
    Fresh = length([Id || Id <- Ids, fresh(Merged, Id)]),
    Total = lists:sum([B - A + 1 || {A, B} <- tuple_to_list(Merged)]),
    io:format("~b ~b~n", [Fresh, Total]),
    erlang:halt(0).

%% Sorted ranges merged into disjoint ones, in increasing order.
merge([], Acc) -> lists:reverse(Acc);
merge([{A, B} | Rest], [{S, E} | Acc]) when A =< E -> merge(Rest, [{S, max(E, B)} | Acc]);
merge([R | Rest], Acc) -> merge(Rest, [R | Acc]).

%% Whether Id lies in a merged range.
fresh(Merged, Id) -> search(Merged, Id, 0, tuple_size(Merged)).

%% Lo becomes the number of merged ranges that start at or before Id.
search(Merged, Id, Lo, Hi) when Lo >= Hi ->
    Lo > 0 andalso Id =< element(2, element(Lo, Merged));
search(Merged, Id, Lo, Hi) ->
    Mid = (Lo + Hi) div 2,
    case element(1, element(Mid + 1, Merged)) =< Id of
        true -> search(Merged, Id, Mid + 1, Hi);
        false -> search(Merged, Id, Lo, Mid)
    end.
