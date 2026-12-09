%% aoc2024-d09, idiomatic: lists throughout. Part 1 merges the expanded
%% blocks, read left to right, with the file blocks read right to left;
%% part 2 keeps the non-empty gaps as a list of {Start, Len} and finds each
%% file's gap by a linear search from the left, empty gaps removed.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    Digits = [C - $0 || <<C>> <= string:trim(Text)],
    io:format("~b ~b~n", [compact_blocks(Digits), compact_files(Digits)]),
    erlang:halt(0).

%% The checksum after moving single blocks.
compact_blocks(Digits) ->
    Blocks = lists:append([lists:duplicate(D, block(I)) || {I, D} <- lists:enumerate(0, Digits)]),
    FromRight = lists:reverse([B || B <- Blocks, B =/= free]),
    merge(lists:sublist(Blocks, length(FromRight)), FromRight, 0, 0).

block(I) when I rem 2 =:= 0 -> I div 2;
block(_) -> free.

%% Position P keeps its block when it holds a file and otherwise takes the
%% next file block from the right.
merge([], _, _, Sum) -> Sum;
merge([free | Blocks], [Id | FromRight], P, Sum) -> merge(Blocks, FromRight, P + 1, Sum + P * Id);
merge([Id | Blocks], FromRight, P, Sum) -> merge(Blocks, FromRight, P + 1, Sum + P * Id).

%% The checksum after moving whole files.
compact_files(Digits) ->
    {Spans, _} = lists:mapfoldl(fun(D, Pos) -> {{Pos, D}, Pos + D} end, 0, Digits),
    Indexed = lists:enumerate(0, Spans),
    Files = [{I div 2, S} || {I, S} <- Indexed, I rem 2 =:= 0],
    Gaps = [S || {I, {_, L} = S} <- Indexed, I rem 2 =:= 1, L > 0],
    {Sum, _} = lists:foldl(fun({Id, {Start, Len}}, {Sum0, Gaps0}) ->
                                   {New, Gaps1} = place(Gaps0, Start, Len),
                                   {Sum0 + Id * (Len * New + Len * (Len - 1) div 2), Gaps1}
                           end, {0, Gaps}, lists:reverse(Files)),
    Sum.

%% The start of a file of length Len at Start after it moves into the
%% leftmost gap before it that fits, and the gaps after the move.
place(Gaps, Start, Len) -> place(Gaps, Start, Len, [], Gaps).

place([{S, L} | Rest], Start, Len, Seen, All) when S < Start ->
    if
        L > Len -> {S, lists:reverse(Seen, [{S + Len, L - Len} | Rest])};
        L =:= Len -> {S, lists:reverse(Seen, Rest)};
        true -> place(Rest, Start, Len, [{S, L} | Seen], All)
    end;
place(_, Start, _, _, All) ->
    {Start, All}.
