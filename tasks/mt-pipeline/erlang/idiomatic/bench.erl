%% mt-pipeline, idiomatic: a producer process, T worker processes and the
%% main process as the consumer; one message per value. Both channels are
%% bounded by credits: a worker asks the producer for one value per free slot
%% of A (its share of `capacity`), and holds one credit per slot of B granted
%% by the consumer (its share of `capacity`), which the consumer gives back
%% for every value it takes. A worker returns its A slot once it has passed
%% the value on.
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
    {Hist, Acc} = consume(T, #{}, 0),
    H = lists:foldl(fun(B, H) -> (H + (maps:get(B, Hist, 0) rem ?P) * (B + 1)) rem ?P end,
                    0, lists:seq(0, 1023)),
    io:format("~s~n", [io_lib:format("~b ~b", [H, Acc])]),
    erlang:halt(0).

%% Worker I's share of a channel's `capacity` slots, at least one.
share(I, T, Capacity) ->
    Extra = if I < Capacity rem T -> 1; true -> 0 end,
    max(1, Capacity div T + Extra).

next(S) -> S * 48271 rem ?M.

produce(_, 0, Workers) ->
    [W ! closed || W <- Workers];
produce(S0, N, Workers) ->
    S = next(S0),
    receive {ask, W} -> W ! {v, S} end,
    produce(S, N - 1, Workers).

mix(S, 0) -> S;
mix(S, K) -> mix(next(S), K - 1).

%% Credit: free slots of B; Held: values taken from A that wait for one.
work(Producer, Consumer, Credit, Held, Closed) ->
    case queue:out(Held) of
        {{value, V}, Rest} when Credit > 0 ->
            Consumer ! {w, self(), mix(V, 32)},
            Producer ! {ask, self()},
            work(Producer, Consumer, Credit - 1, Rest, Closed);
        {empty, _} when Closed ->
            Consumer ! {closed, self()};
        _ ->
            receive
                {v, V} -> work(Producer, Consumer, Credit, queue:in(V, Held), Closed);
                credit -> work(Producer, Consumer, Credit + 1, Held, Closed);
                closed -> work(Producer, Consumer, Credit, Held, true)
            end
    end.

consume(0, Hist, Acc) ->
    {Hist, Acc};
consume(Open, Hist, Acc) ->
    receive
        {w, Worker, W} ->
            Worker ! credit,
            consume(Open,
                    maps:update_with(W rem 1024, fun(Count) -> Count + 1 end, 1, Hist),
                    (Acc + (W rem ?P) * (W rem 1009)) rem ?P);
        {closed, _} ->
            consume(Open - 1, Hist, Acc)
    end.
