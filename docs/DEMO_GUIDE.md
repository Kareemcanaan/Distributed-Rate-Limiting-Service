# Complete Demo Guide

This guide walks you through demonstrating all three days of functionality.

## Prerequisites

```bash
# Install Erlang (if not already installed)
# Windows: https://www.erlang.org/downloads
# Mac: brew install erlang
# Linux: apt-get install erlang

# Install rebar3 (Erlang build tool)
# https://rebar3.org/docs/getting-started/
```

## Quick Start

```bash
# Compile everything
rebar3 compile

# Run all demos
make demo1
make demo2
make demo3
```

## Day 1: Token Bucket Rate Limiting

**What it demonstrates:**
- ETS for high-performance state storage
- Token bucket algorithm
- Concurrent request handling

**Run the demo:**
```bash
make demo1
```

**Or manually:**
```bash
rebar3 shell

% Make requests
limiter:check_request(user1).
% {allow, 9}

limiter:check_request(user1).
% {allow, 8}

% Spam to see rate limiting
[limiter:check_request(user1) || _ <- lists:seq(1, 20)].

% Check stats
limiter:get_stats(user1).
% {ok, 0}
```

**Expected output:**
- First 10 requests: `{allow, N}` with decreasing tokens
- Remaining requests: `{deny, 0}` when bucket is empty
- After waiting, tokens refill automatically

## Day 2: Fault Tolerance & Supervision

**What it demonstrates:**
- "Let it crash" philosophy
- Supervision trees
- ETS heir pattern (data survives crashes)

**Run the demo:**
```bash
make demo2
```

**Or manually:**
```bash
rebar3 shell

% Use some tokens
limiter:check_request(crash_test).
limiter:check_request(crash_test).
limiter:check_request(crash_test).

% Check current state
limiter:get_stats(crash_test).
% {ok, 7}

% Find and kill the process
Pid = whereis(limiter).
exit(Pid, kill).

% Wait a moment for supervisor to restart
timer:sleep(500).

% Check if data survived
limiter:get_stats(crash_test).
% {ok, 7}  <- SAME VALUE! Data survived!

% Verify it's a new process
whereis(limiter).
% Different PID than before
```

**Expected output:**
- Process crashes and restarts automatically
- Token counts are preserved (ETS heir pattern)
- Service continues without data loss

## Day 3A: Hot Code Reloading

**What it demonstrates:**
- Updating code without stopping the service
- Zero-downtime deployments
- code_change/3 callback

**Setup:**
```bash
# Terminal 1: Start load test
make load
```

This will generate continuous traffic. Leave it running.

**In Terminal 2:**
```bash
# Connect to the running node
rebar3 shell

% While traffic is flowing in Terminal 1, watch the output
% You'll see requests being allowed/denied based on current limits

% Now edit the code
% Open src/limiter.erl
% Change line: -define(MAX_TOKENS, 10).
% To:          -define(MAX_TOKENS, 50).

% Hot reload the code (in the shell)
c(limiter).

% Watch Terminal 1 - behavior changes immediately!
% More requests are now allowed without restart
```

**Expected output:**
- Load test continues running (no interruption)
- After reload, rate limits change instantly
- Process PID stays the same (no restart)

**Automated demo:**
```bash
make demo3
```

## Day 3B: Distributed Erlang

**What it demonstrates:**
- Distributed rate limiting across nodes
- RPC calls between nodes
- Shared state across cluster

**Terminal 1 (Server Node):**
```bash
make node1

# Or manually:
erl -sname node1 -setcookie rate_limiter_secret -pa _build/default/lib/*/ebin

% In the shell:
application:ensure_all_started(rate_limiter).
limiter:check_request(user1).
```

**Terminal 2 (Client Node):**
```bash
erl -sname node2 -setcookie rate_limiter_secret -pa _build/default/lib/*/ebin

% Connect to node1
net_adm:ping('node1@YOUR_HOSTNAME').
% pong

% Make remote calls
rpc:call('node1@YOUR_HOSTNAME', limiter, check_request, [user1]).
% {allow, 9}

rpc:call('node1@YOUR_HOSTNAME', limiter, check_request, [user1]).
% {allow, 8}

% Check stats remotely
rpc:call('node1@YOUR_HOSTNAME', limiter, get_stats, [user1]).
% {ok, 8}
```

**Expected output:**
- Nodes connect successfully
- Remote procedure calls work
- Rate limiting is enforced across the cluster

## Performance Testing

**Concurrent users:**
```bash
rebar3 shell

% Spawn 1000 concurrent users
[spawn(fun() -> 
    User = list_to_atom("user" ++ integer_to_list(N)),
    limiter:check_request(User)
end) || N <- lists:seq(1, 1000)].
```

**Benchmark:**
```bash
rebar3 shell

% Time 10,000 requests
timer:tc(fun() ->
    [limiter:check_request(user1) || _ <- lists:seq(1, 10000)]
end).
% {Microseconds, Results}
```

## Troubleshooting

**Issue: "Application rate_limiter not found"**
```bash
# Make sure you compiled first
rebar3 compile

# Or use the shell which auto-compiles
rebar3 shell
```

**Issue: "Table already exists"**
```bash
# Restart the shell
q().
rebar3 shell
```

**Issue: Distributed nodes can't connect**
```bash
# Make sure cookies match
erlang:set_cookie(node(), 'rate_limiter_secret').

# Check node names
node().

# Try ping again
net_adm:ping('node1@YOUR_HOSTNAME').
```

## Interview Talking Points

When demonstrating this project:

1. **ETS Choice**: "I used ETS instead of process state because it allows concurrent reads without blocking. At WhatsApp scale, this is critical."

2. **Heir Pattern**: "The ETS heir process ensures data survives crashes. This is the 'let it crash' philosophy - we don't try to prevent crashes, we design for recovery."

3. **Hot Reloading**: "This is how WhatsApp deploys code to billions of users without downtime. The code_change/3 callback handles state migration."

4. **Token Bucket**: "I chose token bucket over leaky bucket because it allows burst traffic while still enforcing average rate limits."

5. **Supervision Strategy**: "I used rest_for_one because if the heir crashes, the limiter needs to restart to get the new table. But if the limiter crashes, the heir should keep running to preserve data."

## Next Steps

To make this production-ready:

1. **Persistence**: Add Mnesia for distributed, persistent storage
2. **Metrics**: Add Telemetry for observability
3. **API**: Add Cowboy HTTP server for REST API
4. **Configuration**: Make rate limits configurable per user/endpoint
5. **Clustering**: Add automatic node discovery
6. **Testing**: Add PropEr property-based tests

## Architecture Diagram

```
Application: rate_limiter_app
    |
    v
Supervisor: rate_limiter_sup (rest_for_one)
    |
    +-- ets_heir (gen_server)
    |     |
    |     +-- Owns ETS table
    |     +-- Inherits table on limiter crash
    |
    +-- limiter (gen_server)
          |
          +-- Performs rate limiting
          +-- Uses ETS for state
          +-- Hot-reloadable
```

## Key Files

- `src/limiter.erl` - Core rate limiting logic
- `src/ets_heir.erl` - Data persistence across crashes
- `src/rate_limiter_sup.erl` - Supervision tree
- `demo_day1.erl` - Basic functionality demo
- `demo_day2.erl` - Crash recovery demo
- `demo_day3_hot_reload.erl` - Hot reload demo
- `test_load.erl` - Load testing tool
