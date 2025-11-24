#!/usr/bin/env escript
%% Load testing script for hot reload demonstration

-module(test_load).
-export([main/1]).

main(_) ->
    io:format("~n=== LOAD TEST: Continuous Traffic ===~n"),
    io:format("This generates continuous load for hot reload testing~n"),
    io:format("While this runs, you can:~n"),
    io:format("  1. Edit src/limiter.erl~n"),
    io:format("  2. Compile with: c(limiter).~n"),
    io:format("  3. Watch behavior change without stopping traffic~n"),
    io:format("~nPress Ctrl+C twice to stop~n~n"),
    
    %% Add code paths
    code:add_pathsz(filelib:wildcard("_build/default/lib/*/ebin")),
    
    %% Start application
    application:ensure_all_started(rate_limiter),
    timer:sleep(500),
    
    %% Spawn multiple processes to simulate concurrent users
    Users = [list_to_atom("user" ++ integer_to_list(N)) || N <- lists:seq(1, 5)],
    
    io:format("Starting ~p concurrent users...~n~n", [length(Users)]),
    [spawn(fun() -> hammer_user(User) end) || User <- Users],
    
    %% Keep main process alive
    timer:sleep(infinity).

hammer_user(UserId) ->
    case limiter:check_request(UserId) of
        {allow, Tokens} ->
            io:format("[~p] ✓ ALLOW - ~p tokens left~n", [UserId, Tokens]);
        {deny, Tokens} ->
            io:format("[~p] ✗ DENY  - ~p tokens left~n", [UserId, Tokens])
    end,
    timer:sleep(100), % 10 requests per second per user
    hammer_user(UserId).
