%% render-layout, fast: structure of arrays. The fixed fields (parent, axis,
%% pad and the CSR arrays start and kids) are tuples, the changing ones (leaf
%% sizes, gaps, sizes, positions) atomics arrays. A node's size and position
%% take two slots each, at 2 * V + Axis + 1 (axis 0 is x and width, 1 is y and
%% height), so rows and columns share one code path along the main axis.
-module(bench).
-export([main/1]).

-define(P, 1000003).

-record(t, {parent, axis, pad, start, kids, leaf, gap, size}).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Edits] = [binary_to_integer(W)
                        || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    {Drawn, Rng} = lists:mapfoldl(fun draw/2, Seed, lists:seq(0, N - 1)),
    Leaf = atomics:new(2 * N, []),
    Gap = atomics:new(N, []),
    lists:foreach(fun({I, {_, _, W, H, _, G}}) ->
                          atomics:put(Leaf, 2 * I + 1, W),
                          atomics:put(Leaf, 2 * I + 2, H),
                          atomics:put(Gap, I + 1, G)
                  end, lists:zip(lists:seq(0, N - 1), Drawn)),
    Parents = [Q || {Q, _, _, _, _, _} <- Drawn],
    %% CSR: a stable sort by parent keeps each node's children in id order.
    Pairs = lists:keysort(1, tl(lists:zip(Parents, lists:seq(0, N - 1)))),
    %% Count[Q + 1] holds the number of children of Q; slot N + 1 stays 0.
    Count = atomics:new(N + 1, []),
    lists:foreach(fun(Q) -> atomics:add(Count, Q + 1, 1) end, tl(Parents)),
    {Starts, _} = lists:mapfoldl(fun(I, Acc) -> {Acc, Acc + atomics:get(Count, I + 1)} end,
                                 0, lists:seq(0, N)),
    T = #t{parent = list_to_tuple(Parents),
           axis = list_to_tuple([A || {_, A, _, _, _, _} <- Drawn]),
           pad = list_to_tuple([Pd || {_, _, _, _, Pd, _} <- Drawn]),
           start = list_to_tuple(Starts),
           kids = list_to_tuple([I || {_, I} <- Pairs]),
           leaf = Leaf,
           gap = Gap,
           size = atomics:new(2 * N, [])},
    %% Parents have smaller ids than their children: decreasing ids is bottom-up.
    lists:foreach(fun(V) -> measure(V, T) end, lists:seq(N - 1, 0, -1)),
    S = edits(Edits, Rng, 0, N, T),
    io:format("~b ~b~n", [S, positions(N, T)]),
    erlang:halt(0).

below(K, S0) ->
    S = S0 * 48271 rem 2147483647,
    {S rem K, S}.

%% Node I, drawn in the order of the task: {Parent, Axis, W, H, Pad, Gap}.
draw(I, S0) ->
    {Parent, S1} = case I of
                       0 -> {-1, S0};
                       _ -> below(I, S0)
                   end,
    {Axis, S2} = below(2, S1),
    {W, S3} = below(100, S2),
    {H, S4} = below(30, S3),
    {Pad, S5} = below(5, S4),
    {Gap, S6} = below(4, S5),
    {{Parent, Axis, 1 + W, 1 + H, Pad, Gap}, S6}.

%% Sets the size of V from its children's current sizes.
measure(V, #t{start = Start, size = Size} = T) ->
    case {element(V + 1, Start), element(V + 2, Start)} of
        {S, S} ->
            atomics:put(Size, 2 * V + 1, atomics:get(T#t.leaf, 2 * V + 1)),
            atomics:put(Size, 2 * V + 2, atomics:get(T#t.leaf, 2 * V + 2));
        {S, E} ->
            A = element(V + 1, T#t.axis),
            {Main, Cross} = sum_kids(S, E, A, T#t.kids, Size, 0, 0),
            Pad2 = 2 * element(V + 1, T#t.pad),
            atomics:put(Size, 2 * V + A + 1, Pad2 + Main + atomics:get(T#t.gap, V + 1) * (E - S - 1)),
            atomics:put(Size, 2 * V + 2 - A, Pad2 + Cross)
    end.

sum_kids(E, E, _, _, _, Main, Cross) ->
    {Main, Cross};
sum_kids(J, E, A, Kids, Size, Main, Cross) ->
    C = element(J + 1, Kids),
    X = atomics:get(Size, 2 * C + 2 - A),
    sum_kids(J + 1, E, A, Kids, Size, Main + atomics:get(Size, 2 * C + A + 1), max(Cross, X)).

edits(0, _, S, _, _) ->
    S;
edits(K, Rng0, S, N, #t{start = Start, size = Size} = T) ->
    {V, Rng1} = below(N, Rng0),
    Rng = case element(V + 1, Start) =:= element(V + 2, Start) of
              true ->
                  {W, RngA} = below(100, Rng1),
                  {H, RngB} = below(30, RngA),
                  atomics:put(T#t.leaf, 2 * V + 1, 1 + W),
                  atomics:put(T#t.leaf, 2 * V + 2, 1 + H),
                  RngB;
              false ->
                  {G, RngA} = below(4, Rng1),
                  atomics:put(T#t.gap, V + 1, G),
                  RngA
          end,
    up(V, T),
    edits(K - 1, Rng, (S + atomics:get(Size, 1) * 31 + atomics:get(Size, 2)) rem ?P, N, T).

up(-1, _) ->
    ok;
up(V, T) ->
    measure(V, T),
    up(element(V + 1, T#t.parent), T).

%% D after placing every node top-down in id order.
positions(N, T) ->
    Pos = atomics:new(2 * N, []),
    lists:foreach(fun(V) -> place(V, Pos, T) end, lists:seq(0, N - 1)),
    lists:foldl(fun(V, D) ->
                        X = atomics:get(Pos, 2 * V + 1),
                        Y = atomics:get(Pos, 2 * V + 2),
                        W = atomics:get(T#t.size, 2 * V + 1),
                        H = atomics:get(T#t.size, 2 * V + 2),
                        (D + X * 31 + Y * 17 + W * 7 + H) rem ?P
                end, 0, lists:seq(0, N - 1)).

place(V, Pos, #t{start = Start} = T) ->
    A = element(V + 1, T#t.axis),
    Pad = element(V + 1, T#t.pad),
    At = atomics:get(Pos, 2 * V + A + 1) + Pad,
    Cross = atomics:get(Pos, 2 * V + 2 - A) + Pad,
    place_kids(element(V + 1, Start), element(V + 2, Start), A, At, Cross,
               atomics:get(T#t.gap, V + 1), Pos, T).

place_kids(E, E, _, _, _, _, _, _) ->
    ok;
place_kids(J, E, A, At, Cross, Gap, Pos, T) ->
    C = element(J + 1, T#t.kids),
    atomics:put(Pos, 2 * C + A + 1, At),
    atomics:put(Pos, 2 * C + 2 - A, Cross),
    place_kids(J + 1, E, A, At + atomics:get(T#t.size, 2 * C + A + 1) + Gap, Cross, Gap, Pos, T).
