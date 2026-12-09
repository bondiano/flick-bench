%% aoc2024-d16, fast: the input binary as a flat grid (stride W + 1), costs in
%% an atomics array indexed by state Cell * 4 + Facing, and a hand-written
%% binary heap of packed keys (Cost bsl Shift) bor State in a preallocated
%% atomics array.
-module(bench).
-export([main/1]).

-define(UNSEEN, 16#7FFFFFFF).

main([Path | _]) ->
    {ok, Grid} = file:read_file(Path),
    {W, 1} = binary:match(Grid, <<"\n">>),
    {Start, 1} = binary:match(Grid, <<"S">>),
    {End, 1} = binary:match(Grid, <<"E">>),
    States = byte_size(Grid) * 4,
    Shift = shift(States - 1, 0),
    %% A state is pushed only when its cost improves, which only a popped
    %% neighbour does: at most three pushes per state, plus the four seeds.
    Heap = atomics:new(3 * States + 4, []),
    Stride = W + 1,
    Forward = search(Grid, [Start * 4], {1, Stride, -1, -Stride}, Heap, Shift),
    Ends = [End * 4 + D || D <- [0, 1, 2, 3]],
    Backward = search(Grid, Ends, {-1, -Stride, 1, Stride}, Heap, Shift),
    Best = lists:min([atomics:get(Forward, S + 1) || S <- Ends]),
    Tiles = count(Forward, Backward, Best, byte_size(Grid) - 1, 0),
    io:format("~s~n", [io_lib:format("~b ~b", [Best, Tiles])]),
    erlang:halt(0).

shift(0, Bits) -> Bits;
shift(N, Bits) -> shift(N bsr 1, Bits + 1).

%% The cells below or at C with a facing on a cheapest path.
count(_, _, _, -1, N) -> N;
count(Fw, Bw, Best, C, N) ->
    case on_path(Fw, Bw, Best, C * 4, 0) of
        true -> count(Fw, Bw, Best, C - 1, N + 1);
        false -> count(Fw, Bw, Best, C - 1, N)
    end.

on_path(_, _, _, _, 4) -> false;
on_path(Fw, Bw, Best, S, D) ->
    F = atomics:get(Fw, S + D + 1),
    B = atomics:get(Bw, S + D + 1),
    (F =/= ?UNSEEN andalso B =/= ?UNSEEN andalso F + B =:= Best)
        orelse on_path(Fw, Bw, Best, S, D + 1).

%% The cheapest cost of every state from Seeds, where a step moves from cell
%% C facing D to C + element(D + 1, Steps).
search(Grid, Seeds, Steps, Heap, Shift) ->
    States = byte_size(Grid) * 4,
    Dist = atomics:new(States, []),
    fill(Dist, States),
    Len = lists:foldl(fun(S, L) -> relax(Dist, Heap, Shift, S, 0, L) end, 0, Seeds),
    loop(Grid, Steps, Heap, Shift, (1 bsl Shift) - 1, Dist, Len),
    Dist.

fill(_, 0) -> ok;
fill(A, I) -> atomics:put(A, I, ?UNSEEN), fill(A, I - 1).

loop(_, _, _, _, _, _, 0) ->
    ok;
loop(Grid, Steps, Heap, Shift, Mask, Dist, Len0) ->
    {Key, Len1} = pop(Heap, Len0),
    Cost = Key bsr Shift,
    S = Key band Mask,
    case Cost > atomics:get(Dist, S + 1) of
        true ->
            loop(Grid, Steps, Heap, Shift, Mask, Dist, Len1);
        false ->
            C = S bsr 2,
            D = S band 3,
            Ahead = C + element(D + 1, Steps),
            Len2 = case binary:at(Grid, Ahead) of
                       $# -> Len1;
                       _ -> relax(Dist, Heap, Shift, Ahead * 4 + D, Cost + 1, Len1)
                   end,
            Len3 = relax(Dist, Heap, Shift, C * 4 + ((D + 1) band 3), Cost + 1000, Len2),
            Len4 = relax(Dist, Heap, Shift, C * 4 + ((D + 3) band 3), Cost + 1000, Len3),
            loop(Grid, Steps, Heap, Shift, Mask, Dist, Len4)
    end.

relax(Dist, Heap, Shift, T, Next, Len) ->
    case Next < atomics:get(Dist, T + 1) of
        true ->
            atomics:put(Dist, T + 1, Next),
            sift_up(Heap, Len, (Next bsl Shift) bor T),
            Len + 1;
        false ->
            Len
    end.

%% Heap slot I (0-based) is atomics index I + 1.
sift_up(Heap, 0, Key) ->
    atomics:put(Heap, 1, Key);
sift_up(Heap, I, Key) ->
    P = (I - 1) bsr 1,
    PK = atomics:get(Heap, P + 1),
    case PK =< Key of
        true ->
            atomics:put(Heap, I + 1, Key);
        false ->
            atomics:put(Heap, I + 1, PK),
            sift_up(Heap, P, Key)
    end.

pop(Heap, Len) ->
    Top = atomics:get(Heap, 1),
    N = Len - 1,
    sift_down(Heap, N, 0, atomics:get(Heap, N + 1)),
    {Top, N}.

sift_down(Heap, N, I, Last) ->
    C = 2 * I + 1,
    case C < N of
        false ->
            atomics:put(Heap, I + 1, Last);
        true ->
            L = atomics:get(Heap, C + 1),
            {Child, Key} = case C + 1 < N andalso atomics:get(Heap, C + 2) < L of
                               true -> {C + 1, atomics:get(Heap, C + 2)};
                               false -> {C, L}
                           end,
            case Key < Last of
                true ->
                    atomics:put(Heap, I + 1, Key),
                    sift_down(Heap, N, Child, Last);
                false ->
                    atomics:put(Heap, I + 1, Last)
            end
    end.
