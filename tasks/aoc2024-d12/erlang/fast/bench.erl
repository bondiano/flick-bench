%% aoc2024-d12, fast: the grid as one binary with a border of zero bytes
%% (stride W + 2), so neighbours need no bounds checks; an atomics array of
%% visited flags and a flood fill with a list as the stack.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    {W, 1} = binary:match(Text, <<"\n">>),
    H = byte_size(Text) div (W + 1),
    Stride = W + 2,
    Border = binary:copy(<<0>>, Stride),
    Grid = iolist_to_binary([Border,
                             [[0, binary:part(Text, Y * (W + 1), W), 0]
                              || Y <- lists:seq(0, H - 1)],
                             Border]),
    Seen = atomics:new(byte_size(Grid), [{signed, false}]),
    {Price, Discounted} = scan(Grid, Stride, Seen, Stride, Stride * (H + 1), 0, 0),
    io:format("~s~n", [io_lib:format("~b ~b", [Price, Discounted])]),
    erlang:halt(0).

%% Starts a region at every inside cell from I up to End not yet seen.
scan(_Grid, _Stride, _Seen, I, End, P, D) when I >= End ->
    {P, D};
scan(Grid, Stride, Seen, I, End, P, D) ->
    C = binary:at(Grid, I),
    case C =/= 0 andalso atomics:get(Seen, I + 1) =:= 0 of
        true ->
            atomics:put(Seen, I + 1, 1),
            {Area, Perimeter, Corners} = fill(Grid, Stride, Seen, C, [I], 0, 0, 0),
            scan(Grid, Stride, Seen, I + 1, End, P + Area * Perimeter, D + Area * Corners);
        false ->
            scan(Grid, Stride, Seen, I + 1, End, P, D)
    end.

fill(_Grid, _Stride, _Seen, _C, [], Area, Perimeter, Corners) ->
    {Area, Perimeter, Corners};
fill(Grid, Stride, Seen, C, [I | Stack], Area, Perimeter, Corners) ->
    N = I - Stride,
    S = I + Stride,
    BN = binary:at(Grid, N) =:= C,
    BE = binary:at(Grid, I + 1) =:= C,
    BS = binary:at(Grid, S) =:= C,
    BW = binary:at(Grid, I - 1) =:= C,
    K = corner(Grid, C, BN, BE, N + 1) + corner(Grid, C, BE, BS, S + 1)
        + corner(Grid, C, BS, BW, S - 1) + corner(Grid, C, BW, BN, N - 1),
    Stack1 = push(Seen, BW, I - 1, push(Seen, BS, S, push(Seen, BE, I + 1, push(Seen, BN, N, Stack)))),
    fill(Grid, Stride, Seen, C, Stack1, Area + 1,
         Perimeter + 4 - one(BN) - one(BE) - one(BS) - one(BW), Corners + K).

%% A corner on a diagonal: outer when both sides towards it leave the region,
%% inner when both stay and the diagonal cell D leaves.
corner(_Grid, _C, false, false, _D) -> 1;
corner(Grid, C, true, true, D) ->
    case binary:at(Grid, D) of
        C -> 0;
        _ -> 1
    end;
corner(_Grid, _C, _, _, _D) -> 0.

push(Seen, true, J, Stack) ->
    case atomics:get(Seen, J + 1) of
        0 ->
            atomics:put(Seen, J + 1, 1),
            [J | Stack];
        _ ->
            Stack
    end;
push(_Seen, false, _J, Stack) ->
    Stack.

one(true) -> 1;
one(false) -> 0.
