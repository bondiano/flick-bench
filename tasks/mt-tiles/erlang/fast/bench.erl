%% mt-tiles, fast: T worker processes over interleaved rows, tail-recursive
%% loops without intermediate lists, the escape loop with guards only and the
%% partial {S, N} carried in arguments.
-module(bench).
-export([main/1]).

-define(P, 1000003).

main([Path | Rest]) ->
    T = case Rest of
            [] -> 1;
            [Ts | _] -> list_to_integer(Ts)
        end,
    {ok, Text} = file:read_file(Path),
    [Width, Height, MaxIter] = [binary_to_integer(W)
                                || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    Parent = self(),
    Workers = [spawn_link(fun() ->
                                  Parent ! {self(), rows(W, T, Width, Height, MaxIter, 0, 0)}
                          end)
               || W <- lists:seq(0, T - 1)],
    {S, N} = lists:foldl(fun(Pid, {S, N}) ->
                                 receive {Pid, {PS, PN}} -> {(S + PS) rem ?P, N + PN} end
                         end, {0, 0}, Workers),
    io:format("~s~n", [io_lib:format("~b ~b", [S, N])]),
    erlang:halt(0).

rows(Py, _, _, Height, _, S, N) when Py >= Height ->
    {S, N};
rows(Py, T, Width, Height, MaxIter, S, N) ->
    Cy = -6144 + Py * 12288 div Height,
    {S1, N1} = cols(0, Width, Cy, MaxIter, S, N),
    rows(Py + T, T, Width, Height, MaxIter, S1, N1).

cols(Width, Width, _, _, S, N) ->
    {S, N};
cols(Px, Width, Cy, MaxIter, S, N) ->
    I = escape(0, 0, 0, -10240 + Px * 14336 div Width, Cy, MaxIter),
    N1 = if I =:= MaxIter -> N + 1; true -> N end,
    cols(Px + 1, Width, Cy, MaxIter, (S + I) rem ?P, N1).

escape(MaxIter, _, _, _, _, MaxIter) ->
    MaxIter;
escape(I, X, Y, Cx, Cy, MaxIter) ->
    X2 = (X * X) bsr 12,
    Y2 = (Y * Y) bsr 12,
    if
        X2 + Y2 > 16384 -> I;
        true -> escape(I + 1, X2 - Y2 + Cx, ((2 * X * Y) bsr 12) + Cy, Cx, Cy, MaxIter)
    end.
