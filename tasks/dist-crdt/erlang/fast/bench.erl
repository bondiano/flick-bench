%% dist-crdt, fast: counters and sequence numbers in preallocated atomics
%% arrays; a replica's sets are a tuple with one sorted list per element whose
%% entries are Tag * 2 + Removed, so a merge is one linear merge per element
%% and a remove sets the flag bits.
-module(bench).
-export([main/1]).

-define(P, 1000003).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Ops, Elements] = [binary_to_integer(W)
                                || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    %% Counter i of replica r is cell r * N + i + 1.
    Counters = atomics:new(N * N, []),
    Seqs = atomics:new(N, []),
    Empty = erlang:make_tuple(Elements, []),
    Sets0 = erlang:make_tuple(N, Empty),
    Ctx = {N, Elements, Counters, Seqs},
    {Sets1, _} = run(Ops, Ctx, Sets0, Seed),
    First = lists:foldl(fun(Q, Acc) ->
                                merge_counters(0, Q, Ctx),
                                merge_sets(Acc, element(Q + 1, Sets1))
                        end, element(1, Sets1), lists:seq(1, N - 1)),
    V = lists:sum([atomics:get(Counters, I) || I <- lists:seq(1, N)]) rem ?P,
    {C, D, _} = lists:foldl(fun(Set, {C0, D0, E}) ->
                                    case live(Set, 0) of
                                        0 -> {C0, D0, E + 1};
                                        L -> {C0 + 1, (D0 + E * L) rem ?P, E + 1}
                                    end
                            end, {0, 0, 1}, tuple_to_list(First)),
    io:format("~b ~b ~b~n", [V, C, D]),
    erlang:halt(0).

live([], L) -> L;
live([X | Xs], L) -> live(Xs, L + (X band 1 bxor 1)).

run(0, _, Sets, S) ->
    {Sets, S};
run(Left, {N, Elements, Counters, Seqs} = Ctx, Sets, S0) ->
    S1 = S0 * 48271 rem 2147483647,
    R = S1 rem N,
    S2 = S1 * 48271 rem 2147483647,
    S3 = S2 * 48271 rem 2147483647,
    case S2 rem 10 of
        K when K =< 3 ->
            atomics:add(Counters, R * N + R + 1, 1 + S3 rem 5),
            run(Left - 1, Ctx, Sets, S3);
        K when K =< 6 ->
            E = S3 rem Elements + 1,
            Seq = atomics:add_get(Seqs, R + 1, 1),
            Rep = element(R + 1, Sets),
            Set = insert(((R bsl 20) bor Seq) bsl 1, element(E, Rep)),
            run(Left - 1, Ctx, setelement(R + 1, Sets, setelement(E, Rep, Set)), S3);
        K when K =< 8 ->
            E = S3 rem Elements + 1,
            Rep = element(R + 1, Sets),
            Set = [X bor 1 || X <- element(E, Rep)],
            run(Left - 1, Ctx, setelement(R + 1, Sets, setelement(E, Rep, Set)), S3);
        _ ->
            case S3 rem N of
                R ->
                    run(Left - 1, Ctx, Sets, S3);
                Q ->
                    merge_counters(R, Q, Ctx),
                    Rep = merge_sets(element(R + 1, Sets), element(Q + 1, Sets)),
                    run(Left - 1, Ctx, setelement(R + 1, Sets, Rep), S3)
            end
    end.

insert(Entry, [X | Xs]) when X < Entry -> [X | insert(Entry, Xs)];
insert(Entry, Xs) -> [Entry | Xs].

merge_counters(R, Q, {N, _, Counters, _}) ->
    lists:foreach(fun(I) ->
                          C = atomics:get(Counters, Q * N + I),
                          case atomics:get(Counters, R * N + I) of
                              Old when Old < C -> atomics:put(Counters, R * N + I, C);
                              _ -> ok
                          end
                  end, lists:seq(1, N)).

merge_sets(A, B) ->
    list_to_tuple(merge_lists(tuple_to_list(A), tuple_to_list(B))).

merge_lists([], []) -> [];
merge_lists([X | Xs], [Y | Ys]) -> [merge_set(X, Y) | merge_lists(Xs, Ys)].

%% The union of two sorted entry lists; equal tags OR their flags.
merge_set([], B) -> B;
merge_set(A, []) -> A;
merge_set([X | Xs] = A, [Y | Ys] = B) ->
    TX = X bsr 1,
    TY = Y bsr 1,
    if
        TX < TY -> [X | merge_set(Xs, B)];
        TY < TX -> [Y | merge_set(A, Ys)];
        true -> [X bor Y | merge_set(Xs, Ys)]
    end.
