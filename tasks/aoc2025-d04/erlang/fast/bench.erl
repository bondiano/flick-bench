%% aoc2025-d04, fast: the grid as one binary with a border of empty cells
%% (stride W + 2), so neighbours need no bounds checks; an atomics array that
%% holds each roll's neighbour count (-1 for an empty cell) and a list as the
%% stack.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    {W, 1} = binary:match(Text, <<"\n">>),
    H = byte_size(Text) div (W + 1),
    Stride = W + 2,
    Border = binary:copy(<<$.>>, Stride),
    Grid = iolist_to_binary([Border,
                             [[$., binary:part(Text, Y * (W + 1), W), $.]
                              || Y <- lists:seq(0, H - 1)],
                             Border]),
    Offsets = [-Stride - 1, -Stride, -Stride + 1, -1, 1, Stride - 1, Stride, Stride + 1],
    Cells = atomics:new(byte_size(Grid), [{signed, true}]),
    Stack = count(Grid, Cells, Offsets, byte_size(Grid) - 1, []),
    Removed = drain(Cells, Offsets, Stack, 0),
    io:format("~s~n", [io_lib:format("~b ~b", [length(Stack), Removed])]),
    erlang:halt(0).

%% Stores the count of every cell from I down to 0; returns Stack with the
%% accessible rolls pushed.
count(_Grid, _Cells, _Offsets, I, Stack) when I < 0 ->
    Stack;
count(Grid, Cells, Offsets, I, Stack) ->
    case binary:at(Grid, I) of
        $@ ->
            C = length([D || D <- Offsets, binary:at(Grid, I + D) =:= $@]),
            atomics:put(Cells, I + 1, C),
            count(Grid, Cells, Offsets, I - 1, case C < 4 of
                                                    true -> [I | Stack];
                                                    false -> Stack
                                                end);
        _ ->
            atomics:put(Cells, I + 1, -1),
            count(Grid, Cells, Offsets, I - 1, Stack)
    end.

drain(_Cells, _Offsets, [], Removed) ->
    Removed;
drain(Cells, Offsets, [I | Stack], Removed) ->
    atomics:put(Cells, I + 1, -1),
    drain(Cells, Offsets, lower(Cells, I, Offsets, Stack), Removed + 1).

%% Lowers the count of each roll around I; returns Stack with those whose
%% count drops below 4 pushed.
lower(_Cells, _I, [], Stack) ->
    Stack;
lower(Cells, I, [D | Ds], Stack) ->
    J = I + D,
    case atomics:get(Cells, J + 1) of
        -1 ->
            lower(Cells, I, Ds, Stack);
        4 ->
            atomics:put(Cells, J + 1, 3),
            lower(Cells, I, Ds, [J | Stack]);
        C ->
            atomics:put(Cells, J + 1, C - 1),
            lower(Cells, I, Ds, Stack)
    end.
