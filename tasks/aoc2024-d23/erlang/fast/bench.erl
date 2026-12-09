%% aoc2024-d23, fast: names as codes 26*A + B (0..676), the neighbours of
%% each code as one integer used as a bit set, kept in a tuple indexed by
%% code; Bron–Kerbosch over integer bit sets.
-module(bench).
-export([main/1]).

%% Members are read 58 bits at a time, so each piece is a small integer.
-define(CHUNK, 58).
-define(MASK, ((1 bsl ?CHUNK) - 1)).

main([Path | _]) ->
    {ok, Data} = file:read_file(Path),
    Links = [{min(A, B), max(A, B)} || <<P, Q, $-, R, S, $\n>> <= Data,
                                        A <- [26 * (P - $a) + Q - $a],
                                        B <- [26 * (R - $a) + S - $a]],
    Bits = lists:foldl(fun({A, B}, M) ->
                               M1 = maps:update_with(A, fun(V) -> V bor (1 bsl B) end, 1 bsl B, M),
                               maps:update_with(B, fun(V) -> V bor (1 bsl A) end, 1 bsl A, M1)
                       end, #{}, Links),
    Adj = list_to_tuple([maps:get(C, Bits, 0) || C <- lists:seq(0, 675)]),
    Triangles = lists:foldl(fun({A, B}, N) -> N + triangles(Adj, A, B) end, 0, Links),
    Everyone = maps:fold(fun(C, _, S) -> S bor (1 bsl C) end, 0, Bits),
    Best = lists:sort(bron_kerbosch(Adj, [], Everyone, 0, [])),
    {Checksum, _} = lists:foldl(fun(C, {H, I}) -> {H + I * C, I + 1} end, {0, 1}, Best),
    io:format("~s~n", [io_lib:format("~b ~b ~b", [Triangles, length(Best), Checksum])]),
    erlang:halt(0).

near(Adj, C) -> element(C + 1, Adj).

%% Names starting with t have codes 494 .. 519.
is_t(C) -> C >= 494 andalso C < 520.

%% The common neighbours C > B of the link A < B, counted when a code is a
%% name starting with t.
triangles(Adj, A, B) ->
    T = is_t(A) orelse is_t(B),
    fold_bits(fun(C, N) when C > B -> case T orelse is_t(C) of true -> N + 1; false -> N end;
                 (_, N) -> N
              end, 0, near(Adj, A) band near(Adj, B)).

popcount(0) -> 0;
popcount(S) -> 1 + popcount(S band (S - 1)).

%% Folds F over the members of bit set S, lowest first.
fold_bits(F, Acc, S) -> fold_bits(F, Acc, S, 0).

fold_bits(_, Acc, 0, _) -> Acc;
fold_bits(F, Acc, S, Base) ->
    fold_bits(F, fold_piece(F, Acc, S band ?MASK, Base), S bsr ?CHUNK, Base + ?CHUNK).

fold_piece(_, Acc, 0, _) -> Acc;
fold_piece(F, Acc, W, Base) ->
    Low = W band -W,
    fold_piece(F, F(Base + ctz(Low, 0), Acc), W bxor Low, Base).

%% The position of the only set bit of a small integer.
ctz(1, N) -> N;
ctz(L, N) when L band 16#FFFFFFFF =:= 0 -> ctz(L bsr 32, N + 32);
ctz(L, N) when L band 16#FFFF =:= 0 -> ctz(L bsr 16, N + 16);
ctz(L, N) when L band 16#FF =:= 0 -> ctz(L bsr 8, N + 8);
ctz(L, N) -> ctz(L bsr 1, N + 1).

%% The larger of Best and the largest maximal clique that extends R with
%% members of P and none of X.
bron_kerbosch(_, R, 0, 0, Best) when length(R) > length(Best) -> R;
bron_kerbosch(_, _, 0, _, Best) -> Best;
bron_kerbosch(Adj, R, P, X, Best) ->
    {Pivot, _} = fold_bits(fun(U, {V, N}) ->
                                   C = popcount(P band near(Adj, U)),
                                   if C > N -> {U, C}; true -> {V, N} end
                           end, {0, -1}, P bor X),
    {_, _, Found} = fold_bits(fun(V, {P1, X1, B1}) ->
                                      NV = near(Adj, V),
                                      B2 = bron_kerbosch(Adj, [V | R], P1 band NV, X1 band NV, B1),
                                      Bit = 1 bsl V,
                                      {P1 band bnot Bit, X1 bor Bit, B2}
                              end, {P, X, Best}, P band bnot near(Adj, Pivot)),
    Found.
