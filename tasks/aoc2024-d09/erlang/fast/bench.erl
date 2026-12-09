%% aoc2024-d09, fast: two pointers over the blocks in one tuple for part 1;
%% for part 2, nine hand-written binary min-heaps of gap starts in one
%% atomics array, heap K (gaps of length exactly K) holding its 0-based slot
%% S in cell (K - 1) * Cap + S + 1.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Line | _] = binary:split(Text, <<"\n">>),
    Digits = [C - $0 || <<C>> <= Line],
    Blocks = list_to_tuple(lists:append([lists:duplicate(D, block(I))
                                         || {I, D} <- lists:enumerate(0, Digits)])),
    Total = tuple_size(Blocks),
    io:format("~b ~b~n", [part1(Blocks, 0, Total, 0), part2(Digits, Total)]),
    erlang:halt(0).

block(I) when I rem 2 =:= 0 -> I div 2;
block(_) -> -1.

%% The checksum after moving single blocks; positions >= Right are consumed.
part1(_, Left, Right, Sum) when Left >= Right -> Sum;
part1(Blocks, Left, Right, Sum) ->
    case element(Left + 1, Blocks) of
        -1 ->
            case last_file(Blocks, Left, Right - 1) of
                Left -> Sum;
                R -> part1(Blocks, Left + 1, R, Sum + Left * element(R + 1, Blocks))
            end;
        Id ->
            part1(Blocks, Left + 1, Right, Sum + Left * Id)
    end.

%% The largest position in (Left, R] that holds a file block, or Left.
last_file(_, Left, Left) -> Left;
last_file(Blocks, Left, R) ->
    case element(R + 1, Blocks) of
        -1 -> last_file(Blocks, Left, R - 1);
        _ -> R
    end.

%% The checksum after moving whole files.
part2(Digits, Total) ->
    N = length(Digits),
    Cap = N div 2 + 1,
    H = {atomics:new(9 * Cap, [{signed, true}]), atomics:new(9, [{signed, true}]), Cap},
    fill(H, Digits, 0, 0),
    files(H, lists:reverse(Digits), N - 1, Total, 0).

fill(_, [], _, _) -> ok;
fill(H, [D | Ds], I, Pos) ->
    if
        I rem 2 =:= 1, D > 0 -> push(H, D, Pos);
        true -> ok
    end,
    fill(H, Ds, I + 1, Pos + D).

%% Walks the digits from the last one; End is where digit I ends.
files(_, [], _, _, Sum) -> Sum;
files(H, [Len | Ds], I, End, Sum) when I rem 2 =:= 1 ->
    files(H, Ds, I - 1, End - Len, Sum);
files(H, [Len | Ds], I, End, Sum) ->
    Start = End - Len,
    New = case best(H, Len, Start, 0) of
              {_, 0} -> Start;
              {Best, K} when K > Len -> pop(H, K), push(H, K - Len, Best + Len), Best;
              {Best, K} -> pop(H, K), Best
          end,
    files(H, Ds, I - 1, Start, Sum + (I div 2) * (Len * New + Len * (Len - 1) div 2)).

%% The smallest top below Best among heaps K..9 and its heap (0 for none).
best(_, 10, Best, BestK) -> {Best, BestK};
best({Heap, Sizes, Cap} = H, K, Best, BestK) ->
    case atomics:get(Sizes, K) > 0 andalso atomics:get(Heap, (K - 1) * Cap + 1) of
        Top when is_integer(Top), Top < Best -> best(H, K + 1, Top, K);
        _ -> best(H, K + 1, Best, BestK)
    end.

push({Heap, Sizes, Cap}, K, V) ->
    J = atomics:get(Sizes, K),
    atomics:put(Sizes, K, J + 1),
    up(Heap, (K - 1) * Cap + 1, J, V).

%% Sifts V up from slot J; slot S is cell Base + S.
up(Heap, Base, J, V) when J > 0 ->
    P = (J - 1) div 2,
    case atomics:get(Heap, Base + P) of
        PV when PV > V ->
            atomics:put(Heap, Base + J, PV),
            up(Heap, Base, P, V);
        _ ->
            atomics:put(Heap, Base + J, V)
    end;
up(Heap, Base, J, V) ->
    atomics:put(Heap, Base + J, V).

%% Removes the smallest start of heap K, which is not empty.
pop({Heap, Sizes, Cap}, K) ->
    Base = (K - 1) * Cap + 1,
    N = atomics:get(Sizes, K) - 1,
    atomics:put(Sizes, K, N),
    down(Heap, Base, N, 0, atomics:get(Heap, Base + N)).

down(Heap, Base, N, J, V) when 2 * J + 1 < N ->
    C = 2 * J + 1,
    A = atomics:get(Heap, Base + C),
    {Child, CV} = case C + 1 < N andalso atomics:get(Heap, Base + C + 1) of
                      B when is_integer(B), B < A -> {C + 1, B};
                      _ -> {C, A}
                  end,
    if
        CV < V ->
            atomics:put(Heap, Base + J, CV),
            down(Heap, Base, N, Child, V);
        true ->
            atomics:put(Heap, Base + J, V)
    end;
down(Heap, Base, _, J, V) ->
    atomics:put(Heap, Base + J, V).
