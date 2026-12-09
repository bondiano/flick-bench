%% aoc2024-d11, idiomatic: a map from stone value to count, rebuilt every
%% blink.
-module(bench).
-export([main/1]).

-define(P, 1000003).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    [Blinks | Initial] = [binary_to_integer(W)
                          || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    Stones = lists:foldl(fun(N, M) -> maps:update_with(N, fun(C) -> C + 1 end, 1, M) end,
                         #{}, Initial),
    {Part1, Last} = lists:foldl(
                      fun(I, {P1, S0}) ->
                              S = blink(S0),
                              {if I =:= 25 -> total(S); true -> P1 end, S}
                      end, {0, Stones}, lists:seq(1, Blinks)),
    io:format("~s~n", [io_lib:format("~b ~b", [Part1, total(Last)])]),
    erlang:halt(0).

%% The stones that N becomes after one blink.
blink_one(0) -> [1];
blink_one(N) ->
    Digits = integer_to_list(N),
    case length(Digits) rem 2 of
        0 ->
            {Left, Right} = lists:split(length(Digits) div 2, Digits),
            [list_to_integer(Left), list_to_integer(Right)];
        1 -> [N * 2024]
    end.

blink(Stones) ->
    maps:fold(fun(N, Count, Next) ->
                      lists:foldl(fun(M, Acc) ->
                                          maps:update_with(M, fun(C) -> (C + Count) rem ?P end,
                                                           Count, Acc)
                                  end, Next, blink_one(N))
              end, #{}, Stones).

total(Stones) ->
    maps:fold(fun(_, C, Acc) -> (Acc + C) rem ?P end, 0, Stones).
