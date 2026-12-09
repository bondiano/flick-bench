%% mt-pipeline, fast: the credit-based pipeline of the idiomatic version with
%% batches of 256 values per message (a credit covers one batch), the
%% Mersenne reduction for the minstd step, a mask for mod 1024 and the
%% consumer's histogram in a counters array.
-module(bench).
-export([main/1]).

-define(M, 2147483647).
-define(P, 1000003).
-define(BATCH, 256).

main([Path | Rest]) ->
    T = case Rest of
            [] -> 1;
            [Ts | _] -> list_to_integer(Ts)
        end,
    {ok, Text} = file:read_file(Path),
    [Seed, Items, Capacity] = [binary_to_integer(W)
                               || W <- binary:split(Text, [<<" ">>, <<"\n">>], [global, trim_all])],
    Consumer = self(),
    Producer = spawn_link(fun() -> receive {workers, Ws} -> produce(Seed, Items, Ws) end end),
    Workers = [spawn_link(fun() ->
                                  [Producer ! {ask, self()} || _ <- lists:seq(1, share(I, T, Capacity))],
                                  work(Producer, Consumer, share(I, T, Capacity), queue:new(), false)
                          end)
               || I <- lists:seq(0, T - 1)],
    Producer ! {workers, Workers},
    Hist = counters:new(1024, []),
    Acc = consume(T, Hist, 0),
    H = lists:foldl(fun(B, H) -> (H + (counters:get(Hist, B + 1) rem ?P) * (B + 1)) rem ?P end,
                    0, lists:seq(0, 1023)),
    io:format("~s~n", [io_lib:format("~b ~b", [H, Acc])]),
    erlang:halt(0).

share(I, T, Capacity) ->
    Extra = if I < Capacity rem T -> 1; true -> 0 end,
    max(1, Capacity div T + Extra).

step(S) ->
    X = S * 48271,
    R = (X band ?M) + (X bsr 31),
    if R >= ?M -> R - ?M; true -> R end.

produce(_, 0, Workers) ->
    [W ! closed || W <- Workers];
produce(S0, N, Workers) ->
    {S, Batch} = draw(S0, min(N, ?BATCH), []),
    receive {ask, W} -> W ! {v, Batch} end,
    produce(S, N - min(N, ?BATCH), Workers).

draw(S, 0, Batch) -> {S, lists:reverse(Batch)};
draw(S0, K, Batch) ->
    S = step(S0),
    draw(S, K - 1, [S | Batch]).

mix(S, 0) -> S;
mix(S, K) -> mix(step(S), K - 1).

work(Producer, Consumer, Credit, Held, Closed) ->
    case queue:out(Held) of
        {{value, Vs}, Rest} when Credit > 0 ->
            Consumer ! {w, self(), [mix(V, 32) || V <- Vs]},
            Producer ! {ask, self()},
            work(Producer, Consumer, Credit - 1, Rest, Closed);
        {empty, _} when Closed ->
            Consumer ! {closed, self()};
        _ ->
            receive
                {v, Vs} -> work(Producer, Consumer, Credit, queue:in(Vs, Held), Closed);
                credit -> work(Producer, Consumer, Credit + 1, Held, Closed);
                closed -> work(Producer, Consumer, Credit, Held, true)
            end
    end.

consume(0, _, Acc) ->
    Acc;
consume(Open, Hist, Acc) ->
    receive
        {w, Worker, Ws} ->
            Worker ! credit,
            consume(Open, Hist, count(Ws, Hist, Acc));
        {closed, _} ->
            consume(Open - 1, Hist, Acc)
    end.

count([], _, Acc) -> Acc;
count([W | Ws], Hist, Acc) ->
    counters:add(Hist, (W band 1023) + 1, 1),
    count(Ws, Hist, (Acc + (W rem ?P) * (W rem 1009)) rem ?P).
