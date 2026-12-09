%% mt-histogram, idiomatic: T worker processes, chunk C goes to worker C rem T;
%% each sends its partial {Hist, Acc} (Hist a map from bucket to count) back
%% to the parent, which merges them.
-module(bench).
-export([main/1]).

-define(M, 2147483647).
-define(P, 1000003).

main([Path | Rest]) ->
    T = case Rest of
            [] -> 1;
            [Ts | _] -> list_to_integer(Ts)
        end,
    {ok, Text} = file:read_file(Path),
    [Seed, Chunks, PerChunk] = [binary_to_integer(W)
                                || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    Parent = self(),
    Workers = [spawn_link(fun() ->
                                  Chunk = fun(C, {Hist, Acc}) ->
                                                  draw(1 + (Seed + C * 7919) rem (?M - 1),
                                                       PerChunk, Hist, Acc)
                                          end,
                                  Parent ! {self(), lists:foldl(Chunk, {#{}, 0},
                                                                lists:seq(W, Chunks - 1, T))}
                          end)
               || W <- lists:seq(0, T - 1)],
    Partials = [receive {Pid, Partial} -> Partial end || Pid <- Workers],
    {Hist, Acc} = lists:foldl(fun merge/2, {#{}, 0}, Partials),
    H = lists:foldl(fun(B, H) -> (H + (maps:get(B, Hist, 0) rem ?P) * (B + 1)) rem ?P end,
                    0, lists:seq(0, 1023)),
    io:format("~s~n", [io_lib:format("~b ~b", [H, Acc])]),
    erlang:halt(0).

draw(_, 0, Hist, Acc) ->
    {Hist, Acc};
draw(S0, N, Hist, Acc) ->
    S = S0 * 48271 rem ?M,
    draw(S, N - 1,
         maps:update_with(S rem 1024, fun(Count) -> Count + 1 end, 1, Hist),
         (Acc + (S rem ?P) * (S rem 1009)) rem ?P).

merge({Hist, Acc}, {Total, TotalAcc}) ->
    {maps:fold(fun(B, N, T) -> maps:update_with(B, fun(X) -> X + N end, N, T) end,
               Total, Hist),
     (TotalAcc + Acc) rem ?P}.
