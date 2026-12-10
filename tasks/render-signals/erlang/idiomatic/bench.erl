%% render-signals, idiomatic: maps from id to value, to {Deps, Op} and to the
%% list of dependents, a map of each batch's writes and a gb_sets of ids as
%% the priority queue (it also records what is queued).
-module(bench).
-export([main/1]).

-define(P, 1000003).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Batches, Batch] = [binary_to_integer(W)
                                 || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    S = N div 8,
    {Sources, Rng1} = draw_sources(S, Seed, []),
    {DerivedList, Rng2} = draw_derived(lists:seq(S, N - 1), Rng1, []),
    Derived = maps:from_list(DerivedList),
    Values = lists:foldl(fun({I, D}, Vs) -> Vs#{I => eval(D, Vs)} end,
                         maps:from_list(lists:enumerate(0, Sources)), DerivedList),
    Dependents = lists:foldl(fun({I, {Deps, _}}, Acc) ->
                                     lists:foldl(fun(D, A) ->
                                                         maps:update_with(D, fun(L) -> [I | L] end, [I], A)
                                                 end, Acc, Deps)
                             end, #{}, DerivedList),
    G = {S, Batch, Derived, Dependents},
    {_, Final, R, H} = lists:foldl(fun(_, St) -> batch(St, G) end,
                                   {Rng2, Values, 0, 0}, lists:seq(1, Batches)),
    F = maps:fold(fun(I, V, Acc) -> (Acc + (I + 1) * V) rem ?P end, 0, Final),
    io:format("~b ~b ~b~n", [R, H, F]),
    erlang:halt(0).

below(K, S0) ->
    S = S0 * 48271 rem 2147483647,
    {S rem K, S}.

draw_sources(0, Rng, Acc) ->
    {lists:reverse(Acc), Rng};
draw_sources(K, Rng0, Acc) ->
    {V, Rng} = below(1000, Rng0),
    draw_sources(K - 1, Rng, [V | Acc]).

draw_derived([], Rng, Acc) ->
    {lists:reverse(Acc), Rng};
draw_derived([I | Rest], Rng0, Acc) ->
    {K, Rng1} = below(3, Rng0),
    {Deps, Rng2} = lists:mapfoldl(fun(_, R) -> below(I, R) end, Rng1, lists:seq(0, K)),
    {Op, Rng3} = below(3, Rng2),
    draw_derived(Rest, Rng3, [{I, {Deps, Op}} | Acc]).

eval({Deps, Op}, Values) ->
    Vals = [maps:get(D, Values) || D <- Deps],
    case Op of
        0 -> lists:sum(Vals) rem 1000;
        1 -> lists:max(Vals);
        2 -> (3 * hd(Vals) + lists:last(Vals)) rem 1000
    end.

batch({Rng0, Values0, R0, H0}, {S, Batch, _, _} = G) ->
    {Writes, Rng} = lists:foldl(fun(_, {W, R1}) ->
                                        {Src, R2} = below(S, R1),
                                        {V, R3} = below(1000, R2),
                                        {W#{Src => V}, R3}
                                end, {#{}, Rng0}, lists:seq(1, Batch)),
    {Values1, H1, Queue} =
        maps:fold(fun(Src, V, {Vs, H, Q} = Acc) ->
                          case maps:get(Src, Vs) of
                              V -> Acc;
                              _ -> changed(Src, Vs#{Src := V}, H, Q, G)
                          end
                  end, {Values0, H0, gb_sets:empty()}, Writes),
    {Values, R, H} = drain(Queue, Values1, R0, H1, G),
    {Rng, Values, R, H}.

%% Adds a changed signal to the hash and queues its dependents.
changed(I, Values, H, Queue, {_, _, _, Dependents}) ->
    {Values, (H + (I + 1) * (maps:get(I, Values) + 1)) rem ?P,
     lists:foldl(fun gb_sets:add/2, Queue, maps:get(I, Dependents, []))}.

drain(Queue0, Values0, R, H0, {_, _, Derived, _} = G) ->
    case gb_sets:is_empty(Queue0) of
        true ->
            {Values0, R, H0};
        false ->
            {I, Queue1} = gb_sets:take_smallest(Queue0),
            V = eval(maps:get(I, Derived), Values0),
            case maps:get(I, Values0) of
                V ->
                    drain(Queue1, Values0, R + 1, H0, G);
                _ ->
                    {Values, H, Queue} = changed(I, Values0#{I := V}, H0, Queue1, G),
                    drain(Queue, Values, R + 1, H, G)
            end
    end.
