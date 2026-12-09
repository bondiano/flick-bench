%% aoc2024-d22, fast: atomics arrays of 19^4 totals and buyer stamps, indexed
%% by a rolling base-19 number of the last four changes.
-module(bench).
-export([main/1]).

-define(P, 1000003).
-define(MASK, 16#FFFFFF).
-define(SEQS, 130321).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    Totals = atomics:new(?SEQS, [{signed, false}]),
    %% Stamps[K] == Buyer marks sequence K as already offered by this buyer.
    Stamps = atomics:new(?SEQS, [{signed, false}]),
    Sum = parse(Text, Totals, Stamps, 0, 0, 0, 0),
    Best = best(Totals, ?SEQS, 0),
    io:format("~s~n", [io_lib:format("~b ~b", [Sum, Best])]),
    erlang:halt(0).

parse(<<C, Rest/binary>>, T, St, Buyer, Sum, S, Digits) when C >= $0, C =< $9 ->
    parse(Rest, T, St, Buyer, Sum, S * 10 + C - $0, Digits + 1);
parse(<<$\n, Rest/binary>>, T, St, Buyer, Sum, S, Digits) when Digits > 0 ->
    Last = sell(T, St, Buyer + 1, S, S rem 10, 0, 0),
    parse(Rest, T, St, Buyer + 1, (Sum + Last) rem ?P, 0, 0);
parse(<<_, Rest/binary>>, T, St, Buyer, Sum, S, Digits) ->
    parse(Rest, T, St, Buyer, Sum, S, Digits);
parse(<<>>, _, _, _, Sum, _, _) ->
    Sum.

%% Runs one buyer from secret S: their 2000th new secret.
sell(_, _, _, S, _, _, 2000) ->
    S;
sell(T, St, Buyer, S0, Price, Key0, I) ->
    S1 = (S0 bxor (S0 bsl 6)) band ?MASK,
    S2 = S1 bxor (S1 bsr 5),
    S = (S2 bxor (S2 bsl 11)) band ?MASK,
    Q = S rem 10,
    Key = (Key0 * 19 + Q + 9 - Price) rem ?SEQS,
    Ix = Key + 1,
    case I >= 3 andalso atomics:get(St, Ix) =/= Buyer of
        true ->
            atomics:put(St, Ix, Buyer),
            atomics:add(T, Ix, Q);
        false ->
            ok
    end,
    sell(T, St, Buyer, S, Q, Key, I + 1).

best(_, 0, Best) -> Best;
best(T, Ix, Best) -> best(T, Ix - 1, max(Best, atomics:get(T, Ix))).
