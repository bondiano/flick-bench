%% render-table, fast: rows in flat column lists walked together; one pass per
%% query keeps the best K in a bounded gb_sets of packed Cost * N + Id keys
%% (the worst one cached), adds into a 16-slot atomics array of per-category
%% accumulators, and sorts only the K kept keys at the end.
-module(bench).
-export([main/1]).

-define(P, 1000003).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Queries] = [binary_to_integer(W)
                          || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    {Rows, S1} = lists:mapfoldl(fun(_, S) -> new_row(S) end, Seed, lists:seq(1, N)),
    Category = [C || {C, _, _, _} <- Rows],
    Day = [D || {_, _, _, D} <- Rows],
    Weight = [Pr * Q || {_, Pr, Q, _} <- Rows],
    %% Sort costs, smaller first: descending price, descending qty, ascending day.
    Costs = {[100000 - Pr || {_, Pr, _, _} <- Rows], [99 - Q || {_, _, Q, _} <- Rows], Day},
    Cols = {Category, Day, Weight},
    Acc = atomics:new(16, []),
    {A, B, _} = lists:foldl(fun(_, {A0, B0, S}) ->
                                    {Digest, Agg, S2} = query(Cols, Costs, N, Acc, S),
                                    {(A0 + Digest) rem ?P, (B0 + Agg) rem ?P, S2}
                            end, {0, 0, S1}, lists:seq(1, Queries)),
    io:format("~b ~b~n", [A, B]),
    erlang:halt(0).

below(K, S0) ->
    S = S0 * 48271 rem 2147483647,
    {S rem K, S}.

new_row(S0) ->
    {C, S1} = below(16, S0),
    {Pr, S2} = below(100000, S1),
    {Q, S3} = below(100, S2),
    {D, S4} = below(365, S3),
    {{C, 1 + Pr, Q, D}, S4}.

query({Category, Day, Weight}, Costs, N, Acc, S0) ->
    {Mask0, S1} = below(65535, S0),
    {Lo, S2} = below(365, S1),
    {Span, S3} = below(365 - Lo, S2),
    {K0, S4} = below(50, S3),
    {Key, S5} = below(3, S4),
    [atomics:put(Acc, C, 0) || C <- lists:seq(1, 16)],
    Q = {Mask0 + 1, Lo, Lo + Span, K0 + 1, N, Acc},
    Top = scan(Category, Day, Weight, element(Key + 1, Costs), 0, Q, gb_sets:empty(), 0, -1),
    Page = lists:enumerate(1, gb_sets:to_list(Top)),
    Digest = lists:foldl(fun({J, X}, D) -> (D + J * (X rem N + 1)) rem ?P end, 0, Page),
    Agg = lists:foldl(fun(C, G) -> (G + C * (atomics:get(Acc, C) rem ?P)) rem ?P end,
                      0, lists:seq(1, 16)),
    {Digest, Agg, S5}.

%% Walks the columns from row I; Top holds Size keys, Worst its largest.
scan([C | Cs], [D | Ds], [W | Ws], [X | Xs], I, {Mask, Lo, Hi, K, N, Acc} = Q, Top, Size, Worst)
  when (Mask bsr C) band 1 =:= 1, D >= Lo, D =< Hi ->
    atomics:add(Acc, C + 1, W),
    Packed = X * N + I,
    if
        Size < K ->
            scan(Cs, Ds, Ws, Xs, I + 1, Q, gb_sets:insert(Packed, Top), Size + 1,
                 max(Worst, Packed));
        Packed < Worst ->
            Top1 = gb_sets:insert(Packed, gb_sets:delete(Worst, Top)),
            scan(Cs, Ds, Ws, Xs, I + 1, Q, Top1, Size, gb_sets:largest(Top1));
        true ->
            scan(Cs, Ds, Ws, Xs, I + 1, Q, Top, Size, Worst)
    end;
scan([_ | Cs], [_ | Ds], [_ | Ws], [_ | Xs], I, Q, Top, Size, Worst) ->
    scan(Cs, Ds, Ws, Xs, I + 1, Q, Top, Size, Worst);
scan([], _, _, _, _, _, Top, _, _) ->
    Top.
