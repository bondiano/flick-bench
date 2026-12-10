%% dist-raft, idiomatic: a tuple of node records, each log a list with the
%% newest entry first; a follower shares its leader's list once the common
%% prefix is found by walking both.
-module(bench).
-export([main/1]).

-define(P, 1000003).

-record(node, {term = 0, log = [], len = 0, commit = 0, lead = false, side = 0}).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Ticks, Rate] = [binary_to_integer(W)
                              || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    Nodes0 = list_to_tuple([#node{lead = I =:= 1} || I <- lists:seq(1, N)]),
    {Nodes, X} = run(Ticks, N, Rate, Nodes0, Seed, 0),
    List = tuple_to_list(Nodes),
    C = lists:max([Nd#node.commit || Nd <- List]),
    [Low | _] = [Nd || Nd <- List, Nd#node.commit =:= C],
    D = checksum(lists:nthtail(Low#node.len - C, Low#node.log), C, 0),
    io:format("~b ~b ~b~n", [C, D, X]),
    erlang:halt(0).

below(K, S0) ->
    S = S0 * 48271 rem 2147483647,
    {S rem K, S}.

run(0, _, _, Nodes, _, X) ->
    {Nodes, X};
run(T, N, Rate, Nodes0, S0, X0) ->
    {Nodes1, S1} = partition(Rate, Nodes0, S0),
    Ones = length([one || #node{side = 1} <- tuple_to_list(Nodes1)]),
    Maj = case Ones > N div 2 of true -> 1; false -> 0 end,
    Nodes2 = elect(Nodes1, Maj),
    {Nodes3, S2} = append(Nodes2, S1),
    {Nodes4, X1} = replicate_all(1, N, Nodes3, X0),
    run(T - 1, N, Rate, commit(Nodes4, Maj), S2, X1).

partition(Rate, Nodes, S0) ->
    case below(Rate, S0) of
        {0, S1} ->
            {List, S} = lists:mapfoldl(fun(Nd, Sa) ->
                                               {Side, Sb} = below(2, Sa),
                                               {Nd#node{side = Side}, Sb}
                                       end, S1, tuple_to_list(Nodes)),
            {list_to_tuple(List), S};
        {_, S1} ->
            {Nodes, S1}
    end.

last_term(#node{log = [{Term, _} | _]}) -> Term;
last_term(_) -> 0.

%% Elects a leader on side S unless it has one with its highest term.
elect(Nodes, S) ->
    List = lists:enumerate(tuple_to_list(Nodes)),
    OnSide = [Nd || {_, Nd} <- List, Nd#node.side =:= S],
    High = lists:max([Nd#node.term || Nd <- OnSide]),
    case lists:any(fun(Nd) -> Nd#node.lead andalso Nd#node.term =:= High end, OnSide) of
        true ->
            Nodes;
        false ->
            Term = 1 + lists:max([Nd#node.term || {_, Nd} <- List]),
            %% the greatest {last term, length}, the lowest index among equals
            {_, Cand} = lists:max([{{last_term(Nd), Nd#node.len, -I}, I}
                                   || {I, Nd} <- List, Nd#node.side =:= S]),
            list_to_tuple([case Nd#node.side of
                               S -> Nd#node{term = Term, lead = I =:= Cand};
                               _ -> Nd
                           end || {I, Nd} <- List])
    end.

append(Nodes, S0) ->
    {List, S} = lists:mapfoldl(fun(#node{lead = true, term = T, log = Log, len = L} = Nd, Sa) ->
                                       {V, Sb} = below(1000000, Sa),
                                       {Nd#node{log = [{T, V} | Log], len = L + 1}, Sb};
                                  (Nd, Sa) ->
                                       {Nd, Sa}
                               end, S0, tuple_to_list(Nodes)),
    {list_to_tuple(List), S}.

replicate_all(I, N, Nodes, X) when I > N ->
    {Nodes, X};
replicate_all(I, N, Nodes, X0) ->
    case element(I, Nodes) of
        #node{lead = true} = Leader ->
            {Nodes1, X1} = replicate(I, 1, N, Leader, Nodes, X0),
            replicate_all(I + 1, N, Nodes1, X1);
        _ ->
            replicate_all(I + 1, N, Nodes, X0)
    end.

%% Leader I overwrites the logs of the nodes on its side, from node J on.
replicate(_, J, N, _, Nodes, X) when J > N ->
    {Nodes, X};
replicate(I, I, N, Leader, Nodes, X) ->
    replicate(I, I + 1, N, Leader, Nodes, X);
replicate(I, J, N, #node{term = T, side = S, log = Log, len = L} = Leader, Nodes, X) ->
    case element(J, Nodes) of
        #node{side = S, term = TJ} when TJ > T ->
            {setelement(I, Nodes, Leader#node{lead = false}), X};
        #node{side = S, log = LogJ, len = LJ} = F ->
            M = min(L, LJ),
            P = common(M, lists:nthtail(L - M, Log), lists:nthtail(LJ - M, LogJ)),
            Follower = F#node{term = T, lead = false, log = Log, len = L},
            replicate(I, J + 1, N, Leader, setelement(J, Nodes, Follower), X + LJ - P);
        _ ->
            replicate(I, J + 1, N, Leader, Nodes, X)
    end.

%% The length of the common prefix of two logs of length K each.
common(K, [{T, _} | _], [{T, _} | _]) -> K;
common(K, [_ | A], [_ | B]) -> common(K - 1, A, B);
common(_, _, _) -> 0.

commit(Nodes, Maj) ->
    List = tuple_to_list(Nodes),
    case [L || #node{lead = true, side = S, len = L, term = T} = Nd <- List,
               S =:= Maj, L > 0, last_term(Nd) =:= T] of
        [L | _] ->
            list_to_tuple([case Nd#node.side of
                               Maj -> Nd#node{commit = L};
                               _ -> Nd
                           end || Nd <- List]);
        [] ->
            Nodes
    end.

%% Entry K - 1 is the head of a newest-first log of K entries.
checksum([], _, D) -> D;
checksum([{_, V} | Rest], K, D) -> checksum(Rest, K - 1, (D + K * V) rem ?P).
