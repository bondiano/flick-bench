%% render-table, idiomatic: a list of row records; per query lists:filter, a
%% full lists:sort of the selected rows with a comparator, the first K, and a
%% group-by fold into a map from category to its sum.
-module(bench).
-export([main/1]).

-define(P, 1000003).

-record(row, {id, category, price, qty, day}).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Queries] = [binary_to_integer(W)
                          || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    {Rows, S1} = lists:mapfoldl(fun new_row/2, Seed, lists:seq(0, N - 1)),
    {A, B, _} = lists:foldl(fun(_, {A0, B0, S}) ->
                                    {Digest, Agg, S2} = query(Rows, S),
                                    {(A0 + Digest) rem ?P, (B0 + Agg) rem ?P, S2}
                            end, {0, 0, S1}, lists:seq(1, Queries)),
    io:format("~b ~b~n", [A, B]),
    erlang:halt(0).

%% The next minstd draw below K and the new state.
below(K, S0) ->
    S = S0 * 48271 rem 2147483647,
    {S rem K, S}.

new_row(Id, S0) ->
    {Category, S1} = below(16, S0),
    {Price, S2} = below(100000, S1),
    {Qty, S3} = below(100, S2),
    {Day, S4} = below(365, S3),
    {#row{id = Id, category = Category, price = 1 + Price, qty = Qty, day = Day}, S4}.

order(0) -> fun(A, B) -> {B#row.price, A#row.id} =< {A#row.price, B#row.id} end;
order(1) -> fun(A, B) -> {B#row.qty, A#row.id} =< {A#row.qty, B#row.id} end;
order(2) -> fun(A, B) -> {A#row.day, A#row.id} =< {B#row.day, B#row.id} end.

%% The digest and the aggregate of the next query drawn from S0.
query(Rows, S0) ->
    {Mask0, S1} = below(65535, S0),
    {Lo, S2} = below(365, S1),
    {Span, S3} = below(365 - Lo, S2),
    {K0, S4} = below(50, S3),
    {Key, S5} = below(3, S4),
    Mask = Mask0 + 1,
    Hi = Lo + Span,
    Selected = lists:filter(fun(#row{category = C, day = D}) ->
                                    (Mask bsr C) band 1 =:= 1 andalso D >= Lo andalso D =< Hi
                            end, Rows),
    Page = lists:sublist(lists:sort(order(Key), Selected), K0 + 1),
    Digest = lists:sum([(J + 1) * (Id + 1)
                        || {J, #row{id = Id}} <- lists:enumerate(0, Page)]) rem ?P,
    Sums = lists:foldl(fun(#row{category = C, price = Pr, qty = Q}, M) ->
                               maps:update_with(C, fun(S) -> S + Pr * Q end, Pr * Q, M)
                       end, #{}, Selected),
    Agg = maps:fold(fun(C, S, Acc) -> (Acc + (C + 1) * (S rem ?P)) rem ?P end, 0, Sums),
    {Digest, Agg, S5}.
