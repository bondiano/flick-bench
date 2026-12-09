%% aoc2024-d20, fast: distances in a flat tuple with a margin of wall cells
%% around the grid (-1 for walls), scanned with precomputed diamond offsets.
-module(bench).
-export([main/1]).

-define(MIN_SAVING, 100).
%% The largest shortcut radius: no diamond leaves the tuple.
-define(MARGIN, 20).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    {N, 1} = binary:match(Text, <<"\n">>),
    Rows = byte_size(Text) div (N + 1),
    {S, 1} = binary:match(Text, <<"S">>),
    {E, 1} = binary:match(Text, <<"E">>),
    Stride = N + 1,
    W = N + 2 * ?MARGIN,
    %% Text offset P is at 1-based index Pad(P) of the bordered grid.
    Pad = fun(P) -> (P div Stride + ?MARGIN) * W + P rem Stride + ?MARGIN + 1 end,
    Track = [{Pad(P), D} || {P, D} <- walk(Text, E, {1, Stride, -1, -Stride}, S, S, 0, [])],
    Dist = erlang:make_tuple(W * (Rows + 2 * ?MARGIN), -1, Track),
    io:format("~b ~b~n", [shortcuts(Dist, Track, diamond(2, W)),
                          shortcuts(Dist, Track, diamond(20, W))]),
    erlang:halt(0).

%% The track cells as {TextOffset, Distance}, by one walk from Cur (at
%% distance D, reached from Prev) to End; the border is wall, so no step
%% leaves the text.
walk(_, End, _, _, End, D, Acc) ->
    [{End, D} | Acc];
walk(Text, End, Steps, Prev, Cur, D, Acc) ->
    Next = next(Text, Steps, Prev, Cur, 1),
    walk(Text, End, Steps, Cur, Next, D + 1, [{Cur, D} | Acc]).

next(Text, Steps, Prev, Cur, I) ->
    P = Cur + element(I, Steps),
    case P =/= Prev andalso binary:at(Text, P) =/= $# of
        true -> P;
        false -> next(Text, Steps, Prev, Cur, I + 1)
    end.

%% The index offsets DY * W + DX of the diamond of radius R, with their
%% distances.
diamond(R, W) ->
    [{DY * W + DX, abs(DX) + abs(DY)} || DY <- lists:seq(-R, R),
                                         DX <- lists:seq(abs(DY) - R, R - abs(DY))].

%% The number of shortcuts within the diamond Offsets that save at least
%% ?MIN_SAVING steps; walls hold -1, so they never save enough.
shortcuts(Dist, Track, Offsets) ->
    lists:foldl(fun({A, D}, Count) -> scan(Dist, A, D + ?MIN_SAVING, Offsets, Count) end,
                0, Track).

scan(_, _, _, [], Count) ->
    Count;
scan(Dist, A, Least, [{O, L} | Rest], Count) ->
    case element(A + O, Dist) - L >= Least of
        true -> scan(Dist, A, Least, Rest, Count + 1);
        false -> scan(Dist, A, Least, Rest, Count)
    end.
