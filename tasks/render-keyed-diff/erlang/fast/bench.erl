%% render-keyed-diff, fast: rows are {Label, Id} tuples; the diff uses atomics
%% arrays indexed by id (ids are dense) with generation stamps instead of maps,
%% the old list as a tuple for O(1) access by old position, and a preallocated
%% atomics buffer for the LIS tails.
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
-define(POS_MASK, 16#FFFFFFFF).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Rounds] = [binary_to_integer(W)
                         || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    %% Every round creates 2N + 10 rows and the list never exceeds 2N + 10.
    Ids = Rounds * (2 * N + 10) + 1,
    %% OldMark holds (Gen bsl 32) bor OldPosition, NewStamp holds Gen.
    Bufs = {atomics:new(Ids, []), atomics:new(Ids, []), atomics:new(2 * N + 11, [])},
    {List, _, {Ins, Rem, Upd, Mov}} =
        lists:foldl(fun(Op, {Old, Model0, Totals}) ->
                            {New, Model} = apply_op(Op rem 8, N, Old, Model0),
                            {New, Model, diff(Old, New, Op + 1, Bufs, Totals)}
                    end, {[], {Seed, 1}, {0, 0, 0, 0}}, lists:seq(0, 8 * Rounds - 1)),
    io:format("~s~n", [io_lib:format("~b ~b ~b ~b ~b", [Ins, Rem, Upd, Mov, checksum(List, 0)])]),
    erlang:halt(0).

%% The model is {PrngState, NextId}.
below(K, {S0, Id}) ->
    S = S0 * 48271 rem 2147483647,
    {S rem K, {S, Id}}.

new_row(Model0) ->
    {A, Model1} = below(20, Model0),
    {C, Model2} = below(10, Model1),
    {N, {S, Id}} = below(12, Model2),
    Adj = element(A + 1, ?ADJ),
    Colour = element(C + 1, ?COLOUR),
    Noun = element(N + 1, ?NOUN),
    {{<<Adj/binary, " ", Colour/binary, " ", Noun/binary>>, Id}, {S, Id + 1}}.

new_rows(0, Model, Acc) ->
    {lists:reverse(Acc), Model};
new_rows(K, Model0, Acc) ->
    {Row, Model} = new_row(Model0),
    new_rows(K - 1, Model, [Row | Acc]).

apply_op(0, N, _, Model) ->
    new_rows(N, Model, []);
apply_op(1, _, L, Model) ->
    {update(L, 0), Model};
apply_op(2, _, L, Model) when length(L) >= 4 ->
    [X0, X1 | Rest] = L,
    {Mid, [Y | Tail]} = lists:split(length(L) - 4, Rest),
    {[X0, Y | Mid] ++ [X1 | Tail], Model};
apply_op(3, _, [_ | _] = L, Model0) ->
    {I, Model} = below(length(L), Model0),
    {Before, [_ | After]} = lists:split(I, L),
    {Before ++ After, Model};
apply_op(4, N, L, Model0) ->
    {Rows, Model} = new_rows(N, Model0, []),
    {L ++ Rows, Model};
apply_op(5, _, L, Model) ->
    {lists:keysort(1, L), Model};
apply_op(6, _, L, Model) ->
    Kept = [R || {_, Id} = R <- L, Id rem 3 =/= 0],
    insert_rows(10, Kept, length(Kept), Model);
apply_op(7, N, L, Model) when length(L) > 2 * N ->
    {lists:nthtail(length(L) - N, L), Model};
apply_op(_, _, L, Model) ->
    {L, Model}.

%% Appends " !!!" to rows 0, 10, 20, ...
update([], _) -> [];
update([{Label, Id} | Rest], 0) -> [{<<Label/binary, " !!!">>, Id} | update(Rest, 9)];
update([Row | Rest], K) -> [Row | update(Rest, K - 1)].

insert_rows(0, L, _, Model) ->
    {L, Model};
insert_rows(K, L, Len, Model0) ->
    {I, Model1} = below(Len + 1, Model0),
    {Row, Model} = new_row(Model1),
    {Before, After} = lists:split(I, L),
    insert_rows(K - 1, Before ++ [Row | After], Len + 1, Model).

diff(Old, New, Gen, {OldMark, NewStamp, Tails}, {Ins, Rem, Upd, Mov}) ->
    mark_old(Old, OldMark, Gen bsl 32, 0),
    mark_new(New, NewStamp, Gen),
    Removed = removed(Old, NewStamp, Gen, 0),
    {Inserted, Updated, Kept, Lis} =
        scan(New, OldMark, Gen, list_to_tuple(Old), Tails, 0, 0, 0, 0),
    {Ins + Inserted, Rem + Removed, Upd + Updated, Mov + Kept - Lis}.

mark_old([], _, _, _) -> ok;
mark_old([{_, Id} | Rest], OldMark, Base, I) ->
    atomics:put(OldMark, Id, Base bor I),
    mark_old(Rest, OldMark, Base, I + 1).

mark_new([], _, _) -> ok;
mark_new([{_, Id} | Rest], NewStamp, Gen) ->
    atomics:put(NewStamp, Id, Gen),
    mark_new(Rest, NewStamp, Gen).

removed([], _, _, N) -> N;
removed([{_, Id} | Rest], NewStamp, Gen, N) ->
    case atomics:get(NewStamp, Id) of
        Gen -> removed(Rest, NewStamp, Gen, N);
        _ -> removed(Rest, NewStamp, Gen, N + 1)
    end.

%% Counts inserted and updated rows and runs the patience-sorting LIS over the
%% old positions of kept rows in new order.
scan([], _, _, _, _, Ins, Upd, Kept, Lis) ->
    {Ins, Upd, Kept, Lis};
scan([{Label, Id} | Rest], OldMark, Gen, OldT, Tails, Ins, Upd, Kept, Lis) ->
    Mark = atomics:get(OldMark, Id),
    case Mark bsr 32 of
        Gen ->
            Pos = Mark band ?POS_MASK,
            Upd1 = case element(Pos + 1, OldT) of
                       {Label, _} -> Upd;
                       _ -> Upd + 1
                   end,
            At = lower_bound(Tails, Pos, 0, Lis),
            atomics:put(Tails, At + 1, Pos),
            Lis1 = if At =:= Lis -> Lis + 1; true -> Lis end,
            scan(Rest, OldMark, Gen, OldT, Tails, Ins, Upd1, Kept + 1, Lis1);
        _ ->
            scan(Rest, OldMark, Gen, OldT, Tails, Ins + 1, Upd, Kept, Lis)
    end.

%% First index in Tails[0 .. Hi) whose value is >= V.
lower_bound(_, _, Lo, Hi) when Lo >= Hi -> Lo;
lower_bound(Tails, V, Lo, Hi) ->
    Mid = (Lo + Hi) bsr 1,
    case atomics:get(Tails, Mid + 1) < V of
        true -> lower_bound(Tails, V, Mid + 1, Hi);
        false -> lower_bound(Tails, V, Lo, Mid)
    end.

checksum([], H) -> H;
checksum([{Label, Id} | Rest], H) ->
    checksum(Rest, label_hash(Label, (H * 31 + Id rem ?P) rem ?P)).

label_hash(<<B, Rest/binary>>, H) -> label_hash(Rest, (H * 31 + B) rem ?P);
label_hash(<<>>, H) -> H.
