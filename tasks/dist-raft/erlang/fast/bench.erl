%% dist-raft, fast: node fields and all logs in atomics arrays (mutable
%% 64-bit cells); each node's log is Ticks slots of packed entries
%% (Term bsl 32 bor Value) with an explicit length, and replication copies
%% only the suffix after the common prefix. Nodes are 1 .. N.
-module(bench).
-export([main/1]).

-define(P, 1000003).

-record(st, {n, cap, term, lead, side, len, commit, log}).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Ticks, Rate] = [binary_to_integer(W)
                              || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    St = #st{n = N, cap = Ticks, term = atomics:new(N, []), lead = atomics:new(N, []),
             side = atomics:new(N, []), len = atomics:new(N, []), commit = atomics:new(N, []),
             log = atomics:new(N * Ticks, [])},
    atomics:put(St#st.lead, 1, 1),
    X = run(Ticks, Rate, St, Seed, 0),
    {C, Low} = max_commit(1, St, 0, 1),
    D = checksum(0, C, (Low - 1) * Ticks, St#st.log, 0),
    io:format("~b ~b ~b~n", [C, D, X]),
    erlang:halt(0).

next(S) -> S * 48271 rem 2147483647.

get(A, I) -> atomics:get(A, I).

run(0, _, _, _, X) ->
    X;
run(T, Rate, St, S0, X0) ->
    S1 = next(S0),
    S2 = case S1 rem Rate of
             0 -> partition(1, St, S1);
             _ -> S1
         end,
    Maj = case count_ones(1, St, 0) > St#st.n div 2 of true -> 1; false -> 0 end,
    {High, Top} = highs(1, St, Maj, 0, 0),
    case has_leader(1, St, Maj, High) of
        true -> ok;
        false -> elect(1, St, Maj, Top + 1, 0, -1, -1)
    end,
    S3 = append(1, St, S2),
    X1 = replicate_all(1, St, X0),
    commit(1, St, Maj),
    run(T - 1, Rate, St, S3, X1).

partition(I, #st{n = N}, S) when I > N -> S;
partition(I, St, S0) ->
    S = next(S0),
    atomics:put(St#st.side, I, S rem 2),
    partition(I + 1, St, S).

count_ones(I, #st{n = N}, C) when I > N -> C;
count_ones(I, St, C) -> count_ones(I + 1, St, C + get(St#st.side, I)).

highs(I, #st{n = N}, _, High, Top) when I > N -> {High, Top};
highs(I, St, Maj, High, Top) ->
    T = get(St#st.term, I),
    case get(St#st.side, I) of
        Maj -> highs(I + 1, St, Maj, max(High, T), max(Top, T));
        _ -> highs(I + 1, St, Maj, High, max(Top, T))
    end.

has_leader(I, #st{n = N}, _, _) when I > N -> false;
has_leader(I, St, Maj, High) ->
    case get(St#st.side, I) =:= Maj andalso get(St#st.lead, I) =:= 1
        andalso get(St#st.term, I) =:= High of
        true -> true;
        false -> has_leader(I + 1, St, Maj, High)
    end.

last_term(I, St, Len) when Len > 0 -> get(St#st.log, (I - 1) * St#st.cap + Len) bsr 32;
last_term(_, _, _) -> 0.

%% Sets every node on side Maj to term Term and makes the best one lead.
elect(I, #st{n = N} = St, _, _, Cand, _, _) when I > N ->
    atomics:put(St#st.lead, Cand, 1);
elect(I, St, Maj, Term, Cand, BestLast, BestLen) ->
    case get(St#st.side, I) of
        Maj ->
            Len = get(St#st.len, I),
            Last = last_term(I, St, Len),
            atomics:put(St#st.term, I, Term),
            atomics:put(St#st.lead, I, 0),
            case Last > BestLast orelse (Last =:= BestLast andalso Len > BestLen) of
                true -> elect(I + 1, St, Maj, Term, I, Last, Len);
                false -> elect(I + 1, St, Maj, Term, Cand, BestLast, BestLen)
            end;
        _ ->
            elect(I + 1, St, Maj, Term, Cand, BestLast, BestLen)
    end.

append(I, #st{n = N}, S) when I > N -> S;
append(I, St, S0) ->
    case get(St#st.lead, I) of
        1 ->
            S = next(S0),
            Len = get(St#st.len, I),
            atomics:put(St#st.log, (I - 1) * St#st.cap + Len + 1,
                        (get(St#st.term, I) bsl 32) bor (S rem 1000000)),
            atomics:put(St#st.len, I, Len + 1),
            append(I + 1, St, S);
        _ ->
            append(I + 1, St, S0)
    end.

replicate_all(I, #st{n = N}, X) when I > N -> X;
replicate_all(I, St, X) ->
    case get(St#st.lead, I) of
        1 ->
            Leader = {I, get(St#st.side, I), get(St#st.term, I), get(St#st.len, I),
                      (I - 1) * St#st.cap},
            replicate_all(I + 1, St, replicate(Leader, 1, St, X));
        _ ->
            replicate_all(I + 1, St, X)
    end.

%% Leader {I, Side, Term, Len, Base} overwrites the logs of the nodes on its
%% side from node J on and stops at the first one with a higher term.
replicate(_, J, #st{n = N}, X) when J > N -> X;
replicate({I, _, _, _, _} = Leader, I, St, X) -> replicate(Leader, I + 1, St, X);
replicate({I, Si, Ti, Li, Bi} = Leader, J, St, X) ->
    case get(St#st.side, J) =:= Si of
        false ->
            replicate(Leader, J + 1, St, X);
        true ->
            case get(St#st.term, J) > Ti of
                true ->
                    atomics:put(St#st.lead, I, 0),
                    X;
                false ->
                    atomics:put(St#st.term, J, Ti),
                    atomics:put(St#st.lead, J, 0),
                    Bj = (J - 1) * St#st.cap,
                    Lj = get(St#st.len, J),
                    P = scan(min(Li, Lj), Bi, Bj, St#st.log),
                    copy(P + 1, Li, Bi, Bj, St#st.log),
                    atomics:put(St#st.len, J, Li),
                    replicate(Leader, J + 1, St, X + Lj - P)
            end
    end.

scan(0, _, _, _) -> 0;
scan(P, Bi, Bj, Log) ->
    case get(Log, Bi + P) bsr 32 =:= get(Log, Bj + P) bsr 32 of
        true -> P;
        false -> scan(P - 1, Bi, Bj, Log)
    end.

copy(K, Li, _, _, _) when K > Li -> ok;
copy(K, Li, Bi, Bj, Log) ->
    atomics:put(Log, Bj + K, get(Log, Bi + K)),
    copy(K + 1, Li, Bi, Bj, Log).

commit(I, #st{n = N}, _) when I > N -> ok;
commit(I, St, Maj) ->
    Len = get(St#st.len, I),
    case get(St#st.lead, I) =:= 1 andalso get(St#st.side, I) =:= Maj andalso Len > 0
        andalso last_term(I, St, Len) =:= get(St#st.term, I) of
        true -> set_commit(1, St, Maj, Len);
        false -> ok
    end,
    commit(I + 1, St, Maj).

set_commit(J, #st{n = N}, _, _) when J > N -> ok;
set_commit(J, St, Maj, Len) ->
    case get(St#st.side, J) of
        Maj -> atomics:put(St#st.commit, J, Len);
        _ -> ok
    end,
    set_commit(J + 1, St, Maj, Len).

max_commit(I, #st{n = N}, C, Low) when I > N -> {C, Low};
max_commit(I, St, C, Low) ->
    case get(St#st.commit, I) of
        V when V > C -> max_commit(I + 1, St, V, I);
        _ -> max_commit(I + 1, St, C, Low)
    end.

checksum(K, C, _, _, D) when K >= C -> D;
checksum(K, C, Base, Log, D) ->
    V = get(Log, Base + K + 1) band 16#FFFFFFFF,
    checksum(K + 1, C, Base, Log, (D + (K + 1) * V) rem ?P).
