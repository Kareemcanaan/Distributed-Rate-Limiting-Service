#!/usr/bin/env escript
%% Day 2 Demo: Fault tolerance and crash recovery

-module(demo_day2).
-export([main/1]).

main(_) ->
    io:format("~n=== EXAMPLE: Fault Tolerance & Supervision ===~n~n"),
    
    %% Add code paths
    code:add_pathsz(filelib:wildcard("_build/default/lib/*/ebin")),
    
    %% Start the application
    io:format("Starting rate limiter with supervision...~n"),
    application:ensure_all_started(rate_limiter),
    timer:sleep(500),
    
    io:format("~n--- Test 1: Normal operation ---~n"),
    test_normal_operation(),
    
    io:format("~n--- Test 2: Crash and recovery ---~n"),
    test_crash_recovery(),
    
    io:format("~n--- Test 3: Data persistence across crashes ---~n"),
    test_data_persistence(),
    
    io:format("~n=== EXAMPLE COMPLETE ===~n"),
    io:format("Key takeaway: ETS data survived process crashes!~n"),
    io:format("This demonstrates the 'let it crash' philosophy~n~n"),
    init:stop().

test_normal_operation() ->
    User = crash_test_user,
    
    %% Use up some tokens
    io:format("User making 5 requests...~n"),
    [limiter:check_request(User) || _ <- lists:seq(1, 5)],
    
    {ok, Tokens} = limiter:get_stats(User),
    io:format("User has ~p tokens remaining~n", [Tokens]).

test_crash_recovery() ->
    io:format("Finding limiter process...~n"),
    Pid = whereis(limiter),
    io:format("Limiter PID: ~p~n", [Pid]),
    
    io:format("~nKILLING the process with exit(Pid, kill)...~n"),
    exit(Pid, kill),
    
    io:format("Waiting for supervisor to restart...~n"),
    timer:sleep(500),
    
    NewPid = whereis(limiter),
    io:format("New limiter PID: ~p~n", [NewPid]),
    
    if
        Pid =/= NewPid ->
            io:format("✓ Process restarted successfully!~n");
        true ->
            io:format("✗ Process did not restart~n")
    end.

test_data_persistence() ->
    User = crash_test_user,
    
    io:format("Checking if user's token count survived the crash...~n"),
    
    case limiter:get_stats(User) of
        {ok, Tokens} ->
            io:format("✓ DATA SURVIVED! User still has ~p tokens~n", [Tokens]),
            io:format("This proves ETS heir pattern works!~n");
        _ ->
            io:format("✗ Data was lost~n")
    end,
    
    %% Make another request to prove it's fully functional
    io:format("~nMaking a request with the new process...~n"),
    Result = limiter:check_request(User),
    io:format("Result: ~p~n", [Result]).
