#!/usr/bin/env escript
%% Day 3 Demo: Hot Code Reloading

-module(demo_day3_hot_reload).
-export([main/1]).

main(_) ->
    io:format("~n=== EXAMPLE: Hot Code Reloading ===~n~n"),
    
    %% Add code paths
    code:add_pathsz(filelib:wildcard("_build/default/lib/*/ebin")),
    
    io:format("Starting rate limiter...~n"),
    application:ensure_all_started(rate_limiter),
    timer:sleep(500),
    
    io:format("~n--- Phase 1: Original code (10 tokens max) ---~n"),
    test_rate_limit(),
    
    io:format("~n~n*** NOW SIMULATING CODE CHANGE ***~n"),
    io:format("In real demo, you would:~n"),
    io:format("  1. Edit src/limiter.erl - change ?MAX_TOKENS from 10 to 50~n"),
    io:format("  2. In the running shell, type: c(limiter).~n"),
    io:format("  3. Watch the behavior change without restart~n"),
    io:format("~nFor this demo, we'll show the process stays alive...~n~n"),
    
    Pid1 = whereis(limiter),
    io:format("Limiter PID before reload: ~p~n", [Pid1]),
    
    %% Simulate hot reload by calling code_change
    io:format("Triggering code_change callback...~n"),
    sys:suspend(limiter),
    sys:change_code(limiter, limiter, "old_version", []),
    sys:resume(limiter),
    
    Pid2 = whereis(limiter),
    io:format("Limiter PID after reload: ~p~n", [Pid2]),
    
    if
        Pid1 =:= Pid2 ->
            io:format("✓ Same PID - no restart! Hot reload successful!~n");
        true ->
            io:format("Different PID - process restarted~n")
    end,
    
    io:format("~n--- Phase 2: After reload ---~n"),
    test_rate_limit(),
    
    io:format("~n=== EXAMPLE COMPLETE ===~n"),
    io:format("Key takeaway: Code updated without dropping connections!~n"),
    io:format("This enables zero-downtime deployments~n~n"),
    init:stop().

test_rate_limit() ->
    User = hot_reload_test,
    
    io:format("Making 15 rapid requests...~n"),
    Results = [limiter:check_request(User) || _ <- lists:seq(1, 15)],
    
    Allowed = length([R || R = {allow, _} <- Results]),
    Denied = length([R || R = {deny, _} <- Results]),
    
    io:format("Results: ~p allowed, ~p denied~n", [Allowed, Denied]).
