%% aoc2024-d06, fast: the input binary as a flat grid (stride W + 1), one
%% atomics array indexed by cell holding a generation stamp and the four
%% direction bits, so walks never clear it.
-module(bench).
-export([main/1]).

main([Path | _]) ->
    {ok, Grid} = file:read_file(Path),
    {W, 1} = binary:match(Grid, <<"\n">>),
    H = byte_size(Grid) div (W + 1),
    {Start, 1} = binary:match(Grid, <<"^">>),
    Seen = atomics:new(W * H, [{signed, false}]),
    {true, Cells} = run(Grid, W, H, Seen, Start, 1, -1, []),
    {Loops, _} = lists:foldl(
                   fun(Cell, Acc) when Cell =:= Start -> Acc;
                      (Cell, {N, Gen}) ->
                           case run(Grid, W, H, Seen, Start, Gen, Cell, none) of
                               {false, _} -> {N + 1, Gen + 1};
                               {true, _} -> {N, Gen + 1}
                           end
                   end, {0, 2}, Cells),
    io:format("~s~n", [io_lib:format("~b ~b", [length(Cells), Loops])]),
    erlang:halt(0).

%% {true, Cells} when the walk leaves the grid, {false, _} when it repeats a
%% state. Cells are byte offsets in Grid; Extra is the offset of the added
%% obstacle (-1 for none). Cells collects newly seen cells unless it is none.
run(Grid, W, H, Seen, Start, Gen, Extra, Record) ->
    walk(Grid, W, H, Seen, Gen bsl 4, Extra,
         Start rem (W + 1), Start div (W + 1), 0, Record).

walk(Grid, W, H, Seen, Stamp, Extra, X, Y, D, Record0) ->
    I = Y * W + X + 1,
    V = atomics:get(Seen, I),
    {Bits, Record} = case V band (bnot 15) of
                         Stamp -> {V band 15, Record0};
                         _ -> {0, record(Y * (W + 1) + X, Record0)}
                     end,
    Bit = 1 bsl D,
    case Bits band Bit of
        0 ->
            atomics:put(Seen, I, Stamp bor Bits bor Bit),
            {NX, NY} = case D of
                           0 -> {X, Y - 1};
                           1 -> {X + 1, Y};
                           2 -> {X, Y + 1};
                           3 -> {X - 1, Y}
                       end,
            if
                NX < 0; NY < 0; NX >= W; NY >= H ->
                    {true, Record};
                true ->
                    Off = NY * (W + 1) + NX,
                    case Off =:= Extra orelse binary:at(Grid, Off) =:= $# of
                        true -> walk(Grid, W, H, Seen, Stamp, Extra, X, Y, (D + 1) band 3, Record);
                        false -> walk(Grid, W, H, Seen, Stamp, Extra, NX, NY, D, Record)
                    end
            end;
        _ ->
            {false, Record}
    end.

record(_, none) -> none;
record(Cell, Cells) -> [Cell | Cells].
