%% dist-crdt, idiomatic: replicas in a map, each a record of a counter tuple
%% and two maps from element to a sets:set() of tags; a merge unions them.
-module(bench).
-export([main/1]).

-define(P, 1000003).

-record(replica, {counter, adds = #{}, removed = #{}, seq = 0}).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Ops, Elements] = [binary_to_integer(W)
                                || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    Fresh = #replica{counter = erlang:make_tuple(N, 0)},
    Replicas0 = maps:from_list([{R, Fresh} || R <- lists:seq(0, N - 1)]),
    {Replicas, _} = run(Ops, N, Elements, Replicas0, Seed),
    First = lists:foldl(fun(Q, Acc) -> merge(Acc, maps:get(Q, Replicas)) end,
                        maps:get(0, Replicas), lists:seq(1, N - 1)),
    V = lists:sum(tuple_to_list(First#replica.counter)) rem ?P,
    {C, D} = lists:foldl(
               fun(E, {C0, D0}) ->
                       Live = sets:size(sets:subtract(tags(E, First#replica.adds),
                                                      tags(E, First#replica.removed))),
                       case Live of
                           0 -> {C0, D0};
                           _ -> {C0 + 1, (D0 + (E + 1) * Live) rem ?P}
                       end
               end, {0, 0}, lists:seq(0, Elements - 1)),
    io:format("~b ~b ~b~n", [V, C, D]),
    erlang:halt(0).

below(K, S0) ->
    S = S0 * 48271 rem 2147483647,
    {S rem K, S}.

tags(E, Sets) -> maps:get(E, Sets, sets:new()).

union(Into, From) ->
    maps:fold(fun(E, Tags, Acc) ->
                      maps:update_with(E, fun(Old) -> sets:union(Old, Tags) end, Tags, Acc)
              end, Into, From).

merge(R, Q) ->
    Counter = lists:zipwith(fun erlang:max/2, tuple_to_list(R#replica.counter),
                            tuple_to_list(Q#replica.counter)),
    R#replica{counter = list_to_tuple(Counter),
              adds = union(R#replica.adds, Q#replica.adds),
              removed = union(R#replica.removed, Q#replica.removed)}.

run(0, _, _, Replicas, S) ->
    {Replicas, S};
run(Left, N, Elements, Replicas, S0) ->
    {R, S1} = below(N, S0),
    {K, S2} = below(10, S1),
    Rep = maps:get(R, Replicas),
    {Next, S} = step(K, R, Rep, N, Elements, Replicas, S2),
    run(Left - 1, N, Elements, Next, S).

step(K, R, Rep, _, _, Replicas, S0) when K =< 3 ->
    {Inc, S} = below(5, S0),
    Counter = Rep#replica.counter,
    Rep1 = Rep#replica{counter = setelement(R + 1, Counter, element(R + 1, Counter) + 1 + Inc)},
    {Replicas#{R := Rep1}, S};
step(K, R, Rep, _, Elements, Replicas, S0) when K =< 6 ->
    {E, S} = below(Elements, S0),
    Seq = Rep#replica.seq + 1,
    Adds = Rep#replica.adds,
    Rep1 = Rep#replica{seq = Seq,
                       adds = Adds#{E => sets:add_element(R bsl 20 bor Seq, tags(E, Adds))}},
    {Replicas#{R := Rep1}, S};
step(K, R, Rep, _, Elements, Replicas, S0) when K =< 8 ->
    {E, S} = below(Elements, S0),
    case maps:find(E, Rep#replica.adds) of
        {ok, Tags} ->
            Removed = Rep#replica.removed,
            Rep1 = Rep#replica{removed = Removed#{E => sets:union(tags(E, Removed), Tags)}},
            {Replicas#{R := Rep1}, S};
        error ->
            {Replicas, S}
    end;
step(_, R, Rep, N, _, Replicas, S0) ->
    case below(N, S0) of
        {R, S} -> {Replicas, S};
        {Q, S} -> {Replicas#{R := merge(Rep, maps:get(Q, Replicas))}, S}
    end.
