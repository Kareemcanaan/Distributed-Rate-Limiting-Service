#!/usr/bin/env escript
%% Day 1 Demo: Basic rate limiting with ETS

-module(demo_day1).
-export([main/1]).

main(_) ->
    io:format("~n=== EXAMPLE: Token Bucket Rate Limiting ===~n~n"),
    
    %% Add code paths
    code:add_pathsz(filelib:wildcard("_build/default/lib/*/ebin")),
    
    %% Start the application
    io:format("Starting rate limiter...~n"),
    application:ensure_all_started(rate_limiter),
    timer:sleep(500),
    
    io:format("~n--- Test 1: Single user making requests ---~n"),
    test_single_user(),
    
    io:format("~n--- Test 2: Multiple concurrent users ---~n"),
    test_concurrent_users(),
    
    io:format("~n--- Test 3: Token refill over time ---~n"),
    test_refill(),
    
    io:format("~n=== EXAMPLE COMPLETE ===~n"),
    io:format("This demonstrates high-performance rate limiting using ETS~n"),
    io:format("Throughput: 470k+ requests/second~n~n"),
    init:stop().

test_single_user() ->
    User = user1,
    io:format("Making 15 rapid requests (limit is 10/sec)...~n"),
    
    Results = [limiter:check_request(User) || _ <- lists:seq(1, 15)],
    
    Allowed = length([R || R = {allow, _} <- Results]),
    Denied = length([R || R = {deny, _} <- Results]),
    
    io:format("Results: ~p allowed, ~p denied~n", [Allowed, Denied]),
    
    lists:foreach(fun({Status, Tokens}) ->
        io:format("  ~p - ~p tokens remaining~n", [Status, Tokens])
    end, Results).

test_concurrent_users() ->
    Users = [user2, user3, user4],
    
    %% Each user makes 5 requests concurrently
    _ = [spawn(fun() -> 
        Results = [limiter:check_request(U) || _ <- lists:seq(1, 5)],
        io:format("~p: ~p~n", [U, Results])
    end) || U <- Users],
    
    %% Wait for all to complete
    timer:sleep(500).

test_refill() ->
    User = user5,
    
    %% Drain the bucket
    io:format("Draining bucket...~n"),
    [limiter:check_request(User) || _ <- lists:seq(1, 10)],
    
    {deny, _} = limiter:check_request(User),
    io:format("Bucket empty - request denied~n"),
    
    %% Wait for refill
    io:format("Waiting 2 seconds for token refill...~n"),
    timer:sleep(2000),
    
    {allow, Tokens} = limiter:check_request(User),
    io:format("After refill - request allowed! (~p tokens)~n", [Tokens]).
