%% aoc2025-d05, fast: starts and ends in two integer lists, each sorted with
%% lists:sort (Erlang has no mutable array to sort in place); a sweep gives
%% the merged starts and ends as two tuples; ids are parsed by binary matching
%% and binary-searched without allocation.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    {Starts, Ends, Tail} = ranges(Text, [], []),
    {MS, ME} = sweep(lists:sort(Starts), lists:sort(Ends)),
    Fresh = ids(Tail, 0, list_to_tuple(MS), list_to_tuple(ME), 0),
    Total = lists:sum(ME) - lists:sum(MS) + length(MS),
    io:format("~b ~b~n", [Fresh, Total]),
    erlang:halt(0).

%% The starts and ends of the range lines, and the text after the empty line.
ranges(<<"\n", Rest/binary>>, Starts, Ends) -> {Starts, Ends, Rest};
ranges(Bin, Starts, Ends) ->
    {A, <<"-", R1/binary>>} = number(Bin, 0),
    {B, <<"\n", R2/binary>>} = number(R1, 0),
    ranges(R2, [A | Starts], [B | Ends]).

number(<<C, Rest/binary>>, N) when C >= $0, C =< $9 -> number(Rest, N * 10 + C - $0);
number(Rest, N) -> {N, Rest}.

%% The merged starts and ends from the sorted starts and ends. The k-th
%% smallest start never exceeds the k-th smallest end, so a merged range ends
%% at end k - 1 exactly when start k lies past it.
sweep([S0 | Ss], Es) -> sweep(Ss, Es, S0, [], []).

sweep([], [E], Open, MS, ME) -> {lists:reverse(MS, [Open]), lists:reverse(ME, [E])};
sweep([S | Ss], [E | Es], Open, MS, ME) when S > E -> sweep(Ss, Es, S, [Open | MS], [E | ME]);
sweep([_ | Ss], [_ | Es], Open, MS, ME) -> sweep(Ss, Es, Open, MS, ME).

%% The number of fresh ids in the id lines, Id being the one being read.
ids(<<"\n", Rest/binary>>, Id, MS, ME, Fresh) ->
    ids(Rest, 0, MS, ME, Fresh + fresh(MS, ME, Id, 0, tuple_size(MS)));
ids(<<C, Rest/binary>>, Id, MS, ME, Fresh) -> ids(Rest, Id * 10 + C - $0, MS, ME, Fresh);
ids(<<>>, _, _, _, Fresh) -> Fresh.

%% 1 when Id lies in a merged range, else 0; Lo becomes the number of merged
%% ranges that start at or before Id.
fresh(_, ME, Id, Lo, Hi) when Lo >= Hi ->
    case Lo > 0 andalso Id =< element(Lo, ME) of
        true -> 1;
        false -> 0
    end;
fresh(MS, ME, Id, Lo, Hi) ->
    Mid = (Lo + Hi) bsr 1,
    case element(Mid + 1, MS) =< Id of
        true -> fresh(MS, ME, Id, Mid + 1, Hi);
        false -> fresh(MS, ME, Id, Lo, Mid)
    end.
