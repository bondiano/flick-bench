%% aoc2025-d07, fast: the input binary as the grid (stride W + 1) and two
%% atomics arrays of path counts (column X at index X + 1), swapped between
%% rows. A count is kept in 1..P (P standing for 0), so 0 marks a column
%% without a beam.
-module(bench).
-export([main/1]).

-define(P, 1000003).

main([Path | _]) ->
    {ok, Grid} = file:read_file(Path),
    {W, 1} = binary:match(Grid, <<"\n">>),
    H = byte_size(Grid) div (W + 1),
    {Start, 1} = binary:match(Grid, <<"S">>),
    Cur = atomics:new(W, [{signed, false}]),
    Next = atomics:new(W, [{signed, false}]),
    atomics:put(Cur, Start + 1, 1),
    {Hit, Last} = rows(Grid, W, H, 1, Cur, Next, 0),
    Total = total(Last, W, 0),
    io:format("~s~n", [io_lib:format("~b ~b", [Hit, Total])]),
    erlang:halt(0).

%% Moves the beams down through rows Y..H-1; the counts of the last row and
%% the splitters hit.
rows(_Grid, _W, H, Y, Cur, _Next, Hit) when Y >= H ->
    {Hit, Cur};
rows(Grid, W, H, Y, Cur, Next, Hit) ->
    Hit1 = row(Grid, Y * (W + 1), Cur, Next, 0, W, Hit),
    rows(Grid, W, H, Y + 1, Next, Cur, Hit1).

%% Moves the beams of columns X..W-1 of Cur into Next (clearing Cur), Base
%% being the row's offset in Grid.
row(_Grid, _Base, _Cur, _Next, W, W, Hit) ->
    Hit;
row(Grid, Base, Cur, Next, X, W, Hit) ->
    case atomics:get(Cur, X + 1) of
        0 ->
            row(Grid, Base, Cur, Next, X + 1, W, Hit);
        N ->
            atomics:put(Cur, X + 1, 0),
            case binary:at(Grid, Base + X) of
                $^ ->
                    add(Next, X, N),
                    add(Next, X + 2, N),
                    row(Grid, Base, Cur, Next, X + 1, W, Hit + 1);
                _ ->
                    add(Next, X + 1, N),
                    row(Grid, Base, Cur, Next, X + 1, W, Hit)
            end
    end.

%% Adds N (in 1..P) to the count at index I, keeping it in 1..P.
add(Counts, I, N) ->
    S = atomics:get(Counts, I) + N,
    atomics:put(Counts, I, if S > ?P -> S - ?P; true -> S end).

total(_Counts, 0, T) -> T;
total(Counts, I, T) -> total(Counts, I - 1, (T + atomics:get(Counts, I)) rem ?P).
