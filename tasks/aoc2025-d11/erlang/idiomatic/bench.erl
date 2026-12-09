%% aoc2025-d11, idiomatic: maps from names (binaries) to outputs, incoming
%% counts and path counts; one topological order by Kahn's algorithm with a
%% stack.
-module(bench).
-export([main/1]).

-define(P, 1000003).

main([Path | _]) ->
    {ok, Text} = file:read_file(Path),
    Devices = [parse(Line) || Line <- binary:split(Text, <<"\n">>, [global, trim_all])],
    Outputs = maps:from_list(Devices),
    Incoming = lists:foldl(
                 fun({Name, Outs}, In) ->
                         lists:foldl(fun(O, I) -> maps:update_with(O, fun(N) -> N + 1 end, 1, I) end,
                                     maps:merge(#{Name => 0}, In), Outs)
                 end, #{}, Devices),
    Sources = maps:keys(maps:filter(fun(_, N) -> N =:= 0 end, Incoming)),
    Order = kahn(Sources, Outputs, Incoming, []),
    %% part 1: paths from you; part 2: paths from svr by visited set
    %% {none, dac, fft, both}
    Start = {#{<<"you">> => 1}, #{<<"svr">> => {1, 0, 0, 0}}},
    {Paths, States} = lists:foldl(fun(Name, Acc) -> push(Name, Outputs, Acc) end, Start, Order),
    {_, _, _, Both} = maps:get(<<"out">>, States, {0, 0, 0, 0}),
    io:format("~s~n", [io_lib:format("~b ~b", [maps:get(<<"out">>, Paths, 0), Both])]),
    erlang:halt(0).

parse(Line) ->
    [Name, Rest] = binary:split(Line, <<": ">>),
    {Name, binary:split(Rest, <<" ">>, [global])}.

%% Every device in a topological order, taking devices from Stack, which
%% have no incoming links left.
kahn([], _, _, Done) ->
    lists:reverse(Done);
kahn([Name | Rest], Outputs, Incoming, Done) ->
    Take = fun(O, {In, Stack}) ->
                   N = maps:get(O, In) - 1,
                   {In#{O := N}, if N =:= 0 -> [O | Stack]; true -> Stack end}
           end,
    {Incoming2, Stack2} = lists:foldl(Take, {Incoming, Rest}, maps:get(Name, Outputs, [])),
    kahn(Stack2, Outputs, Incoming2, [Name | Done]).

%% Pushes the counts of Name along its outputs.
push(Name, Outputs, {Paths, States}) ->
    Here = maps:get(Name, Paths, 0),
    From = maps:get(Name, States, {0, 0, 0, 0}),
    lists:foldl(
      fun(O, {Ps, Ss}) ->
              S = plus(arrive(O, From), maps:get(O, Ss, {0, 0, 0, 0})),
              {Ps#{O => (maps:get(O, Ps, 0) + Here) rem ?P}, Ss#{O => S}}
      end, {Paths, States}, maps:get(Name, Outputs, [])).

%% The counts of a path after it arrives at a device.
arrive(<<"dac">>, {A, B, C, D}) -> {0, (A + B) rem ?P, 0, (C + D) rem ?P};
arrive(<<"fft">>, {A, B, C, D}) -> {0, 0, (A + C) rem ?P, (B + D) rem ?P};
arrive(_, S) -> S.

plus({A, B, C, D}, {E, F, G, H}) ->
    {(A + E) rem ?P, (B + F) rem ?P, (C + G) rem ?P, (D + H) rem ?P}.
