%% render-layout, idiomatic: a persistent tree of node records. An edit rebuilds
%% the path from the root to the edited node, re-measuring each node on it from
%% its children; the random state is threaded as a value.
-module(bench).
-export([main/1]).

-define(P, 1000003).

-record(node, {axis, w, h, pad, gap, width = 0, height = 0, kids = []}).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Seed, N, Edits] = [binary_to_integer(W)
                        || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    {Drawn, Rng} = lists:mapfoldl(fun draw/2, Seed, lists:seq(0, N - 1)),
    Parents = [Parent || {Parent, _} <- Drawn],
    %% Going down from the last id, each node's children arrive in decreasing
    %% id order and are put in front.
    Pending = lists:foldl(fun attach/2, #{}, lists:reverse(lists:zip(lists:seq(0, N - 1), Drawn))),
    [Root] = maps:get(-1, Pending),
    Inner = sets:from_list(Parents, [{version, 2}]),
    Shape = {list_to_tuple(Parents),
             list_to_tuple(ranks(Parents)),
             list_to_tuple([not sets:is_element(I, Inner) || I <- lists:seq(0, N - 1)])},
    {Last, _, S} = lists:foldl(fun(_, State) -> edit(Shape, N, State) end,
                               {Root, Rng, 0}, lists:seq(1, Edits)),
    io:format("~b ~b~n", [S, place(0, 0, 0, Last)]),
    erlang:halt(0).

below(K, S0) ->
    S = S0 * 48271 rem 2147483647,
    {S rem K, S}.

%% Node I, drawn in the order of the task: {Parent, Node}.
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
    AxisName = case Axis of
                   0 -> row;
                   1 -> column
               end,
    {{Parent, #node{axis = AxisName, w = 1 + W, h = 1 + H, pad = Pad, gap = Gap}}, S6}.

%% Adds node I, whose children are all in Pending, to its parent's children.
attach({I, {Parent, Node}}, Pending) ->
    Kids = maps:get(I, Pending, []),
    Siblings = maps:get(Parent, Pending, []),
    maps:put(Parent, [measure(Node#node{kids = Kids}) | Siblings], maps:remove(I, Pending)).

%% The index of each node among its siblings.
ranks(Parents) ->
    {Ranks, _} = lists:mapfoldl(fun(Q, Counts) ->
                                        R = maps:get(Q, Counts, 0),
                                        {R, Counts#{Q => R + 1}}
                                end, #{}, Parents),
    Ranks.

%% The node with its size measured from its children.
measure(#node{kids = [], w = W, h = H} = Node) ->
    Node#node{width = W, height = H};
measure(#node{axis = Axis, pad = Pad, gap = Gap, kids = Kids} = Node) ->
    Widths = [K#node.width || K <- Kids],
    Heights = [K#node.height || K <- Kids],
    Gaps = Gap * (length(Kids) - 1),
    case Axis of
        row ->
            Node#node{width = 2 * Pad + lists:sum(Widths) + Gaps,
                      height = 2 * Pad + lists:max(Heights)};
        column ->
            Node#node{width = 2 * Pad + lists:max(Widths),
                      height = 2 * Pad + lists:sum(Heights) + Gaps}
    end.

%% The child indices from the root down to V.
path_to(_, 0, Acc) ->
    Acc;
path_to({Parents, Ranks, _} = Shape, V, Acc) ->
    path_to(Shape, element(V + 1, Parents), [element(V + 1, Ranks) | Acc]).

%% Node with Change applied to the node at Path below it and every node on the
%% way re-measured.
update(Change, [], Node) ->
    measure(Change(Node));
update(Change, [R | Rest], #node{kids = Kids} = Node) ->
    {Before, [Kid | After]} = lists:split(R, Kids),
    measure(Node#node{kids = Before ++ [update(Change, Rest, Kid) | After]}).

edit({_, _, Leaves} = Shape, N, {Root, Rng0, S}) ->
    {V, Rng1} = below(N, Rng0),
    {Change, Rng} =
        case element(V + 1, Leaves) of
            true ->
                {W, RngA} = below(100, Rng1),
                {H, RngB} = below(30, RngA),
                {fun(Node) -> Node#node{w = 1 + W, h = 1 + H} end, RngB};
            false ->
                {Gap, RngA} = below(4, Rng1),
                {fun(Node) -> Node#node{gap = Gap} end, RngA}
        end,
    #node{width = Width, height = Height} = New = update(Change, path_to(Shape, V, []), Root),
    {New, Rng, (S + Width * 31 + Height) rem ?P}.

%% D plus the terms of Node at (X, Y) and of every node inside it.
place(D, X, Y, #node{axis = Axis, pad = Pad, gap = Gap, width = W, height = H, kids = Kids}) ->
    Here = (D + X * 31 + Y * 17 + W * 7 + H) rem ?P,
    {Total, _} =
        lists:foldl(fun(#node{width = KW, height = KH} = Kid, {Acc, Along}) ->
                            case Axis of
                                row -> {place(Acc, X + Pad + Along, Y + Pad, Kid), Along + KW + Gap};
                                column -> {place(Acc, X + Pad, Y + Pad + Along, Kid), Along + KH + Gap}
                            end
                    end, {Here, 0}, Kids),
    Total.
