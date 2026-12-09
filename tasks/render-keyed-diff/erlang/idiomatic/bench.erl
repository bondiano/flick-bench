%% render-keyed-diff, idiomatic: a list of row records, a map from id to old
%% index, patience-sorting LIS over a gb_sets of tails.
-module(bench).
-export([main/1]).

-define(ADJ, {<<"quick">>, <<"silent">>, <<"brave">>, <<"tiny">>, <<"bright">>,
              <<"calm">>, <<"eager">>, <<"fancy">>, <<"gentle">>, <<"happy">>,
              <<"jolly">>, <<"kind">>, <<"lively">>, <<"merry">>, <<"nimble">>,
              <<"odd">>, <<"proud">>, <<"quiet">>, <<"rapid">>, <<"witty">>}).
-define(COLOUR, {<<"red">>, <<"amber">>, <<"green">>, <<"teal">>, <<"blue">>,
                 <<"indigo">>, <<"violet">>, <<"white">>, <<"black">>, <<"grey">>}).
-define(NOUN, {<<"table">>, <<"lamp">>, <<"river">>, <<"cloud">>, <<"piano">>,
               <<"garden">>, <<"rocket">>, <<"pencil">>, <<"window">>, <<"bridge">>,
               <<"candle">>, <<"harbor">>}).
-define(P, 1000003).

-record(row, {id, label}).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Rounds] = [binary_to_integer(W)
                         || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    Ops = [K || _ <- lists:seq(1, Rounds), K <- lists:seq(0, 7)],
    {List, _, {Ins, Rem, Upd, Mov}} =
        lists:foldl(fun(K, {Old, Model0, Totals}) ->
                            {New, Model} = apply_op(K, N, Old, Model0),
                            {New, Model, diff(Old, New, Totals)}
                    end, {[], {Seed, 1}, {0, 0, 0, 0}}, Ops),
    io:format("~s~n", [io_lib:format("~b ~b ~b ~b ~b", [Ins, Rem, Upd, Mov, checksum(List)])]),
    erlang:halt(0).

%% The model is {PrngState, NextId}.
below(K, {S0, Id}) ->
    S = S0 * 48271 rem 2147483647,
    {S rem K, {S, Id}}.

new_row(Model0) ->
    {A, Model1} = below(20, Model0),
    {C, Model2} = below(10, Model1),
    {N, {S, Id}} = below(12, Model2),
    Label = iolist_to_binary([element(A + 1, ?ADJ), " ", element(C + 1, ?COLOUR), " ",
                              element(N + 1, ?NOUN)]),
    {#row{id = Id, label = Label}, {S, Id + 1}}.

new_rows(N, Model) ->
    lists:mapfoldl(fun(_, M) -> new_row(M) end, Model, lists:seq(1, N)).

apply_op(0, N, _, Model) ->
    new_rows(N, Model);
apply_op(1, _, L, Model) ->
    {[case I rem 10 of
          0 -> R#row{label = <<Label/binary, " !!!">>};
          _ -> R
      end || {I, #row{label = Label} = R} <- lists:enumerate(0, L)], Model};
apply_op(2, _, L, Model) when length(L) >= 4 ->
    Last = length(L) - 2,
    A = lists:nth(2, L),
    B = lists:nth(Last + 1, L),
    {[case I of
          1 -> B;
          Last -> A;
          _ -> R
      end || {I, R} <- lists:enumerate(0, L)], Model};
apply_op(3, _, [_ | _] = L, Model0) ->
    {I, Model} = below(length(L), Model0),
    {Before, [_ | After]} = lists:split(I, L),
    {Before ++ After, Model};
apply_op(4, N, L, Model0) ->
    {Rows, Model} = new_rows(N, Model0),
    {L ++ Rows, Model};
apply_op(5, _, L, Model) ->
    {lists:keysort(#row.label, L), Model};
apply_op(6, _, L, Model) ->
    insert_rows(10, [R || #row{id = Id} = R <- L, Id rem 3 =/= 0], Model);
apply_op(7, N, L, Model) when length(L) > 2 * N ->
    {lists:nthtail(length(L) - N, L), Model};
apply_op(_, _, L, Model) ->
    {L, Model}.

insert_rows(0, L, Model) ->
    {L, Model};
insert_rows(K, L, Model0) ->
    {I, Model1} = below(length(L) + 1, Model0),
    {Row, Model} = new_row(Model1),
    {Before, After} = lists:split(I, L),
    insert_rows(K - 1, Before ++ [Row | After], Model).

diff(Old, New, {Ins, Rem, Upd, Mov}) ->
    OldIndex = maps:from_list([{Id, {I, Label}}
                               || {I, #row{id = Id, label = Label}} <- lists:enumerate(0, Old)]),
    NewIds = sets:from_list([Id || #row{id = Id} <- New], [{version, 2}]),
    Removed = length([Id || #row{id = Id} <- Old, not sets:is_element(Id, NewIds)]),
    {Kept, Inserted, Updated} =
        lists:foldl(fun(#row{id = Id, label = Label}, {K, I, U}) ->
                            case OldIndex of
                                #{Id := {OldI, Label}} -> {[OldI | K], I, U};
                                #{Id := {OldI, _}} -> {[OldI | K], I, U + 1};
                                #{} -> {K, I + 1, U}
                            end
                    end, {[], 0, 0}, New),
    Moved = length(Kept) - lis(lists:reverse(Kept)),
    {Ins + Inserted, Rem + Removed, Upd + Updated, Mov + Moved}.

%% Length of the longest strictly increasing subsequence: Tails holds the
%% smallest tail of each length, and each value replaces the first tail >= it.
lis(Seq) ->
    gb_sets:size(lists:foldl(fun place/2, gb_sets:new(), Seq)).

place(V, Tails) ->
    case gb_sets:next(gb_sets:iterator_from(V, Tails)) of
        none -> gb_sets:insert(V, Tails);
        {T, _} -> gb_sets:insert(V, gb_sets:delete(T, Tails))
    end.

checksum(L) ->
    lists:foldl(fun(#row{id = Id, label = Label}, H0) ->
                        lists:foldl(fun(B, H) -> (H * 31 + B) rem ?P end,
                                    (H0 * 31 + Id rem ?P) rem ?P,
                                    binary_to_list(Label))
                end, 0, L).
