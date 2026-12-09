%% mt-tiles, idiomatic: T worker processes, row Py goes to worker Py rem T;
%% each folds an escape function over its pixels and sends its partial {S, N}
%% back to the parent, which combines them.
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
                                  Pixel = fun(Count, {S, N}) ->
                                                  {(S + Count) rem ?P,
                                                   N + if Count =:= MaxIter -> 1; true -> 0 end}
                                          end,
                                  Row = fun(Py, Acc) ->
                                                Cy = -6144 + Py * 12288 div Height,
                                                lists:foldl(fun(Px, A) ->
                                                                    Cx = -10240 + Px * 14336 div Width,
                                                                    Pixel(escape(Cx, Cy, MaxIter), A)
                                                            end, Acc, lists:seq(0, Width - 1))
                                        end,
                                  Parent ! {self(), lists:foldl(Row, {0, 0},
                                                                lists:seq(W, Height - 1, T))}
                          end)
               || W <- lists:seq(0, T - 1)],
    Partials = [receive {Pid, Partial} -> Partial end || Pid <- Workers],
    {S, N} = lists:foldl(fun({PS, PN}, {S, N}) -> {(S + PS) rem ?P, N + PN} end,
                         {0, 0}, Partials),
    io:format("~s~n", [io_lib:format("~b ~b", [S, N])]),
    erlang:halt(0).

%% The escape count of the fixed-point point {Cx, Cy}.
escape(Cx, Cy, MaxIter) ->
    escape(0, 0, 0, Cx, Cy, MaxIter).

escape(MaxIter, _, _, _, _, MaxIter) ->
    MaxIter;
escape(I, X, Y, Cx, Cy, MaxIter) ->
    X2 = (X * X) bsr 12,
    Y2 = (Y * Y) bsr 12,
    case X2 + Y2 > 16384 of
        true -> I;
        false -> escape(I + 1, X2 - Y2 + Cx, ((2 * X * Y) bsr 12) + Cy, Cx, Cy, MaxIter)
    end.
