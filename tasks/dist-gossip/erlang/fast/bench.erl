%% dist-gossip, fast: bit masks in two atomics arrays allocated once (the node
%% masks and this round's deliveries), the minstd step by Mersenne reduction,
%% a mask for below(16), and a running count of complete nodes kept by
%% injection and delivery.
-module(bench).
-export([main/1]).

-define(M, 2147483647).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Fanout, R] = [binary_to_integer(W)
                            || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    Known = atomics:new(N, [{signed, false}]),
    Incoming = atomics:new(N, [{signed, false}]),
    Cfg = {N, Fanout, R, (1 bsl R) - 1, Known, Incoming},
    {Rounds, Messages} = round(0, Seed, 0, 0, Cfg),
    io:format("~b ~b~n", [Rounds, Messages]),
    erlang:halt(0).

step(S) ->
    X = S * 48271,
    case (X band ?M) + (X bsr 31) of
        V when V >= ?M -> V - ?M;
        V -> V
    end.

round(T, S0, Msgs0, Complete0, {N, _, R, Full, Known, _} = Cfg) ->
    Complete1 = case T < R of
                    true -> merge(Known, T * 7919 rem N + 1, 1 bsl T, Full, Complete0);
                    false -> Complete0
                end,
    {S, Msgs} = sends(1, S0, Msgs0, Cfg),
    Complete = deliver(1, Complete1, Cfg),
    case T >= R - 1 andalso Complete =:= N of
        true -> {T + 1, Msgs};
        false -> round(T + 1, S, Msgs, Complete, Cfg)
    end.

%% Ors Bits into node I's mask, counting the node if that completes it.
merge(Known, I, Bits, Full, Complete) ->
    Was = atomics:get(Known, I),
    case Was =/= Full andalso Was bor Bits =:= Full of
        true -> atomics:put(Known, I, Full), Complete + 1;
        false -> atomics:put(Known, I, Was bor Bits), Complete
    end.

sends(I, S, Msgs, {N, _, _, _, _, _}) when I > N -> {S, Msgs};
sends(I, S0, Msgs, {_, Fanout, _, _, Known, _} = Cfg) ->
    case atomics:get(Known, I) of
        0 -> sends(I + 1, S0, Msgs, Cfg);
        M -> sends(I + 1, fan(Fanout, M, S0, Cfg), Msgs + Fanout, Cfg)
    end.

fan(0, _, S, _) -> S;
fan(K, M, S0, {N, _, _, _, _, Incoming} = Cfg) ->
    S1 = step(S0),
    S2 = step(S1),
    case S2 band 15 of
        0 -> ok;
        _ ->
            J = S1 rem N + 1,
            atomics:put(Incoming, J, atomics:get(Incoming, J) bor M)
    end,
    fan(K - 1, M, S2, Cfg).

deliver(I, Complete, {N, _, _, _, _, _}) when I > N -> Complete;
deliver(I, Complete, {_, _, _, Full, Known, Incoming} = Cfg) ->
    case atomics:get(Incoming, I) of
        0 -> deliver(I + 1, Complete, Cfg);
        Inc ->
            atomics:put(Incoming, I, 0),
            deliver(I + 1, merge(Known, I, Inc, Full, Complete), Cfg)
    end.
