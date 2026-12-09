%% aoc2024-d22, idiomatic: a map of totals keyed by a tuple of the four
%% changes and a map per buyer as the set of sequences already offered.
-module(bench).
-export([main/1]).

-define(P, 1000003).
-define(MASK, 16#FFFFFF).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    Initials = [binary_to_integer(L) || L <- binary:split(Text, <<"\n">>, [global, trim_all])],
    {Sum, Totals} = lists:foldl(fun buyer/2, {0, #{}}, Initials),
    Best = lists:max([0 | maps:values(Totals)]),
    io:format("~s~n", [io_lib:format("~b ~b", [Sum, Best])]),
    erlang:halt(0).

buyer(Initial, {Sum, Totals}) ->
    Secrets = secrets(Initial, 2000, [Initial]),
    Prices = [S rem 10 || S <- Secrets],
    Changes = lists:zipwith(fun(A, B) -> B - A end, lists:droplast(Prices), tl(Prices)),
    {Totals1, _Seen} = offers(Changes, tl(Prices), Totals, #{}),
    {(Sum + lists:last(Secrets)) rem ?P, Totals1}.

%% The initial secret and the next N, in order.
secrets(_, 0, Acc) ->
    lists:reverse(Acc);
secrets(S, N, Acc) ->
    S1 = next(S),
    secrets(S1, N - 1, [S1 | Acc]).

next(S0) ->
    S1 = (S0 bxor (S0 bsl 6)) band ?MASK,
    S2 = (S1 bxor (S1 bsr 5)) band ?MASK,
    (S2 bxor (S2 bsl 11)) band ?MASK.

%% Walks the changes with the price reached by each; the first time a buyer
%% offers a sequence, its price joins the sequence's total.
offers([A | [B, C, D | _] = Rest], [_ | [_, _, Price | _] = Prices], Totals, Seen) ->
    Key = {A, B, C, D},
    case Seen of
        #{Key := _} ->
            offers(Rest, Prices, Totals, Seen);
        _ ->
            Total = maps:get(Key, Totals, 0),
            offers(Rest, Prices, Totals#{Key => Total + Price}, Seen#{Key => true})
    end;
offers(_, _, Totals, Seen) ->
    {Totals, Seen}.
