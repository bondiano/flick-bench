%% dist-gossip, idiomatic: each node's knowledge is a `sets` set of rumor ids
%% in a map from node to set; the deliveries of a round collect in another map
%% and are merged once the round's sends are done.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Fanout, R] = [binary_to_integer(W)
                            || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    Known = maps:from_list([{I, sets:new()} || I <- lists:seq(0, N - 1)]),
    {Rounds, Messages} = round(0, Known, {Seed, 0}, {N, Fanout, R}),
    io:format("~b ~b~n", [Rounds, Messages]),
    erlang:halt(0).

%% Plays round T; Acc is {PrngState, Messages}.
round(T, Known0, Acc0, {N, Fanout, R} = Cfg) ->
    Known1 = case T < R of
                 true -> maps:update_with(T * 7919 rem N, fun(S) -> sets:add_element(T, S) end, Known0);
                 false -> Known0
             end,
    {Acc, Incoming} =
        lists:foldl(fun(I, {A, In}) ->
                            M = maps:get(I, Known1),
                            case sets:is_empty(M) of
                                true -> {A, In};
                                false -> send(Fanout, M, N, A, In)
                            end
                    end, {Acc0, #{}}, lists:seq(0, N - 1)),
    Known = maps:fold(fun(J, Got, K) ->
                              maps:update_with(J, fun(S) -> sets:union(S, Got) end, K)
                      end, Known1, Incoming),
    Done = T >= R - 1 andalso lists:all(fun(S) -> sets:size(S) =:= R end, maps:values(Known)),
    case Done of
        true -> {T + 1, element(2, Acc)};
        false -> round(T + 1, Known, Acc, Cfg)
    end.

%% Sends M to K drawn peers.
send(0, _, _, Acc, In) -> {Acc, In};
send(K, M, N, {S0, Msgs}, In) ->
    S1 = S0 * 48271 rem 2147483647,
    S2 = S1 * 48271 rem 2147483647,
    J = S1 rem N,
    In1 = case S2 rem 16 =:= 0 of
              true -> In;
              false -> maps:update_with(J, fun(S) -> sets:union(S, M) end, M, In)
          end,
    send(K - 1, M, N, {S2, Msgs + 1}, In1).
