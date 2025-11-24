#!/usr/bin/env escript
%% Comprehensive test suite

-module(test_all).
-export([main/1]).

main(_) ->
    io:format("~n╔════════════════════════════════════════════════════════╗~n"),
    io:format("║  Distributed Hot-Reloadable Rate Limiter Test Suite   ║~n"),
    io:format("╚════════════════════════════════════════════════════════╝~n~n"),
    
    %% Add code paths
    code:add_pathsz(filelib:wildcard("_build/default/lib/*/ebin")),
    
    %% Start application
    io:format("Starting application...~n"),
    {ok, _} = application:ensure_all_started(rate_limiter),
    timer:sleep(500),
    io:format("✓ Application started~n~n"),
    
    %% Run tests
    Tests = [
        {"Token Bucket Algorithm", fun test_token_bucket/0},
        {"Concurrent Users", fun test_concurrent/0},
        {"Token Refill", fun test_refill/0},
        {"Crash Recovery", fun test_crash_recovery/0},
        {"Data Persistence", fun test_data_persistence/0},
        {"Hot Code Reload", fun test_hot_reload/0},
        {"Performance", fun test_performance/0}
    ],
    
    Results = lists:map(fun({Name, TestFun}) ->
        io:format("─────────────────────────────────────────────────────────~n"),
        io:format("Test: ~s~n", [Name]),
        io:format("─────────────────────────────────────────────────────────~n"),
        try
            TestFun(),
            io:format("✓ PASSED~n~n"),
            {Name, pass}
        catch
            Error:Reason:Stack ->
                io:format("✗ FAILED: ~p:~p~n", [Error, Reason]),
                io:format("Stack: ~p~n~n", [Stack]),
                {Name, fail}
        end
    end, Tests),
    
    %% Summary
    Passed = length([R || R = {_, pass} <- Results]),
    Failed = length([R || R = {_, fail} <- Results]),
    Total = length(Results),
    
    io:format("╔════════════════════════════════════════════════════════╗~n"),
    io:format("║                      SUMMARY                           ║~n"),
    io:format("╠════════════════════════════════════════════════════════╣~n"),
    io:format("║  Total:  ~2b tests                                      ║~n", [Total]),
    io:format("║  Passed: ~2b tests                                      ║~n", [Passed]),
    io:format("║  Failed: ~2b tests                                      ║~n", [Failed]),
    io:format("╚════════════════════════════════════════════════════════╝~n~n"),
    
    if
        Failed =:= 0 ->
            io:format("🎉 All tests passed! System is working perfectly.~n~n"),
            init:stop(0);
        true ->
            io:format("⚠️  Some tests failed. Please review the output above.~n~n"),
            init:stop(1)
    end.

%% Test: Token bucket algorithm works correctly
test_token_bucket() ->
    User = test_bucket_user,
    
    %% Should allow first 10 requests
    Results = [limiter:check_request(User) || _ <- lists:seq(1, 15)],
    Allowed = length([R || R = {allow, _} <- Results]),
    Denied = length([R || R = {deny, _} <- Results]),
    
    io:format("  Made 15 requests: ~p allowed, ~p denied~n", [Allowed, Denied]),
    
    true = Allowed =:= 10,
    true = Denied =:= 5,
    
    io:format("  ✓ Token bucket enforces 10 req/sec limit~n").

%% Test: Multiple users can make requests concurrently
test_concurrent() ->
    Users = [list_to_atom("concurrent_user" ++ integer_to_list(N)) || N <- lists:seq(1, 10)],
    
    %% Spawn concurrent requests
    Parent = self(),
    [spawn(fun() ->
        Result = limiter:check_request(U),
        Parent ! {result, U, Result}
    end) || U <- Users],
    
    %% Collect results
    Results = [receive {result, U, R} -> {U, R} after 5000 -> timeout end || U <- Users],
    
    %% All should succeed (first request for each user)
    AllAllowed = lists:all(fun({_, {allow, _}}) -> true; (_) -> false end, Results),
    
    io:format("  Spawned ~p concurrent users~n", [length(Users)]),
    io:format("  All requests allowed: ~p~n", [AllAllowed]),
    
    true = AllAllowed,
    io:format("  ✓ Concurrent access works~n").

%% Test: Tokens refill over time
test_refill() ->
    User = test_refill_user,
    
    %% Drain bucket
    [limiter:check_request(User) || _ <- lists:seq(1, 10)],
    {deny, 0} = limiter:check_request(User),
    
    io:format("  Drained bucket - request denied~n"),
    
    %% Wait for refill
    io:format("  Waiting 2 seconds for refill...~n"),
    timer:sleep(2000),
    
    %% Should allow again
    {allow, Tokens} = limiter:check_request(User),
    
    io:format("  After refill: ~p tokens available~n", [Tokens]),
    
    true = Tokens > 0,
    io:format("  ✓ Token refill works~n").

%% Test: Process crashes and restarts
test_crash_recovery() ->
    Pid1 = whereis(limiter),
    io:format("  Original PID: ~p~n", [Pid1]),
    
    %% Kill the process
    exit(Pid1, kill),
    io:format("  Killed process~n"),
    
    %% Wait for restart
    timer:sleep(500),
    
    Pid2 = whereis(limiter),
    io:format("  New PID: ~p~n", [Pid2]),
    
    true = Pid1 =/= Pid2,
    true = is_pid(Pid2),
    
    io:format("  ✓ Supervisor restarted process~n").

%% Test: Data survives crashes
test_data_persistence() ->
    User = test_persistence_user,
    
    %% Use some tokens
    [limiter:check_request(User) || _ <- lists:seq(1, 3)],
    {ok, TokensBefore} = limiter:get_stats(User),
    
    io:format("  Tokens before crash: ~p~n", [TokensBefore]),
    
    %% Crash the process
    Pid = whereis(limiter),
    exit(Pid, kill),
    timer:sleep(500),
    
    %% Check if data survived
    {ok, TokensAfter} = limiter:get_stats(User),
    
    io:format("  Tokens after crash: ~p~n", [TokensAfter]),
    
    true = TokensBefore =:= TokensAfter,
    io:format("  ✓ ETS data survived crash~n").

%% Test: Hot code reload preserves PID
test_hot_reload() ->
    Pid1 = whereis(limiter),
    io:format("  PID before reload: ~p~n", [Pid1]),
    
    %% Simulate hot reload
    sys:suspend(limiter),
    sys:change_code(limiter, limiter, "old_version", []),
    sys:resume(limiter),
    
    Pid2 = whereis(limiter),
    io:format("  PID after reload: ~p~n", [Pid2]),
    
    true = Pid1 =:= Pid2,
    
    %% Verify still functional
    {allow, _} = limiter:check_request(hot_reload_test),
    
    io:format("  ✓ Hot reload without restart~n").

%% Test: Performance benchmark
test_performance() ->
    User = perf_test_user,
    
    %% Benchmark 10,000 requests
    {Time, _} = timer:tc(fun() ->
        [limiter:check_request(User) || _ <- lists:seq(1, 10000)]
    end),
    
    RequestsPerSec = trunc(10000 / (Time / 1000000)),
    
    io:format("  10,000 requests in ~.2f ms~n", [Time / 1000]),
    io:format("  Throughput: ~p req/sec~n", [RequestsPerSec]),
    
    true = RequestsPerSec > 10000, % Should handle at least 10k req/sec
    io:format("  ✓ Performance acceptable~n").
