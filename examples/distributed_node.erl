#!/usr/bin/env escript
%% Day 3 Demo: Distributed Erlang - Node 1 (Server)

-module(demo_day3_node1).
-export([main/1]).

main(_) ->
    io:format("~n=== EXAMPLE: Distributed Rate Limiter (Server Node) ===~n~n"),
    
    %% Add code paths
    code:add_pathsz(filelib:wildcard("_build/default/lib/*/ebin")),
    
    %% Start distributed node
    io:format("Starting as distributed node 'node1@127.0.0.1'...~n"),
    net_kernel:start(['node1@127.0.0.1', longnames]),
    erlang:set_cookie(node(), 'rate_limiter_secret'),
    
    io:format("Node name: ~p~n", [node()]),
    io:format("Cookie: ~p~n", [erlang:get_cookie()]),
    
    %% Start the application
    io:format("~nStarting rate limiter application...~n"),
    application:ensure_all_started(rate_limiter),
    timer:sleep(500),
    
    io:format("~n--- Server is ready ---~n"),
    io:format("This node is running the rate limiter service~n"),
    io:format("Other nodes can connect and make requests~n"),
    io:format("~nTo test from another node:~n"),
    io:format("  net_adm:ping('node1@127.0.0.1').~n"),
    io:format("  rpc:call('node1@127.0.0.1', limiter, check_request, [user1]).~n"),
    
    io:format("~nMaking some local requests...~n"),
    lists:foreach(fun(N) ->
        Result = limiter:check_request(list_to_atom("user" ++ integer_to_list(N))),
        io:format("  user~p: ~p~n", [N, Result])
    end, lists:seq(1, 5)),
    
    io:format("~nPress Ctrl+C to stop (or wait 60 seconds)...~n"),
    timer:sleep(60000),
    init:stop().
