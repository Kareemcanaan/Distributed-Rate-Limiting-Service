# Quick Start Guide

## Installation Complete! ✓

Erlang and rebar3 have been installed on your system.

## Using the CLI Tool (Recommended)

The easiest way to use the rate limiter:

```bash
# Run all tests
rate_limiter test

# Run all examples
rate_limiter examples

# Run specific example
rate_limiter example basic
rate_limiter example fault-tolerance
rate_limiter example hot-reload

# Load testing
rate_limiter load

# Show help
rate_limiter help
```

## Using Make

```bash
# Run integration tests
make test

# Run all examples
make examples

# Run specific examples
make basic
make fault-tolerance
make hot-reload

# Load testing
make load
```

## Run Individual Examples

### Basic Rate Limiting
```bash
escript examples/basic_rate_limiting.erl
```

**What you'll see:**
- Rate limiting in action (10 requests/sec limit)
- Multiple concurrent users
- Token refill over time

### Fault Tolerance
```bash
escript examples/fault_tolerance_demo.erl
```

**What you'll see:**
- Process crashes and automatically restarts
- Data survives the crash (ETS heir pattern)
- Supervision tree in action

### Hot Code Reloading
```bash
escript examples/hot_reload_demo.erl
```

**What you'll see:**
- Code changes without process restart
- Same PID before and after reload
- Zero-downtime deployment simulation

## Interactive Mode

For hands-on experimentation:

```bash
escript rebar3 shell
```

Then try:
```erlang
%% Make requests
limiter:check_request(user1).
% {allow, 9}

limiter:check_request(user1).
% {allow, 8}

%% Spam to see rate limiting
[limiter:check_request(user1) || _ <- lists:seq(1, 20)].

%% Check stats
limiter:get_stats(user1).
% {ok, 0}

%% Test crash recovery
Pid = whereis(limiter).
exit(Pid, kill).
timer:sleep(500).
limiter:check_request(user1).  % Still works!
```

## Load Testing

To generate continuous traffic for hot reload testing:

```bash
escript test_load.erl
```

While this runs, you can:
1. Open another terminal
2. Run `escript rebar3 shell`
3. Edit `src/limiter.erl` - change `?MAX_TOKENS` from 10 to 50
4. In the shell, type: `c(limiter).`
5. Watch the behavior change in the load test window!

## Distributed Erlang (Advanced)

### Terminal 1 (Server):
```bash
escript demo_day3_node1.erl
```

### Terminal 2 (Client):
```bash
erl -sname node2 -setcookie rate_limiter_secret -pa _build/default/lib/*/ebin

%% In the Erlang shell:
net_adm:ping('node1@127.0.0.1').
rpc:call('node1@127.0.0.1', limiter, check_request, [user1]).
```

## Project Structure

```
rate_limiter/
├── src/
│   ├── limiter.erl              # Core rate limiting logic
│   ├── ets_heir.erl             # Data persistence across crashes
│   ├── rate_limiter_sup.erl     # Supervision tree
│   ├── rate_limiter_app.erl     # Application entry point
│   └── rate_limiter.app.src     # Application metadata
├── demo_day1.erl                # Day 1 demonstration
├── demo_day2.erl                # Day 2 demonstration
├── demo_day3_hot_reload.erl     # Day 3 demonstration
├── test_load.erl                # Load testing tool
├── run_all_demos.bat            # Run all demos
└── DEMO_GUIDE.md                # Detailed guide
```

## Key Concepts Demonstrated

### Day 1: ETS & Token Bucket
- **ETS (Erlang Term Storage)**: In-memory database for high-performance concurrent access
- **Token Bucket Algorithm**: Rate limiting that allows bursts while enforcing average limits
- **gen_server**: OTP behavior for building reliable servers

### Day 2: Supervision & Fault Tolerance
- **"Let It Crash"**: Don't try to prevent all errors, design for recovery
- **Supervision Trees**: Automatically restart failed processes
- **ETS Heir Pattern**: Data survives process crashes by transferring table ownership

### Day 3: Hot Code Reloading & Distribution
- **Hot Code Reloading**: Update code without stopping the service
- **code_change/3**: Callback for migrating state during upgrades
- **Distributed Erlang**: Multiple nodes communicating transparently

## Troubleshooting

**Issue: "escript: command not found"**
```bash
# Add Erlang to PATH
set PATH=%PATH%;C:\Program Files\Erlang OTP\bin
```

**Issue: "Application rate_limiter not found"**
```bash
# Recompile
escript rebar3 compile
```

**Issue: "Table already exists"**
```bash
# Just restart the demo - tables are cleaned up automatically
```

## What Makes This WhatsApp-Scale?

1. **ETS Concurrent Access**: Millions of reads/writes per second without locks
2. **Hot Reloading**: Deploy to billions of users without downtime
3. **Fault Tolerance**: Crashes don't lose data or stop service
4. **Distribution**: Scale horizontally across multiple nodes

## Interview Talking Points

- "I used ETS instead of process state for concurrent access at scale"
- "The heir pattern ensures data survives crashes - this is 'let it crash' in practice"
- "Hot code reloading is how WhatsApp deploys without downtime"
- "Token bucket allows burst traffic while enforcing average rate limits"
- "rest_for_one supervision strategy ensures proper restart ordering"

## Next Steps

See `DEMO_GUIDE.md` for:
- Detailed explanations of each demo
- Manual testing procedures
- Performance benchmarking
- Production enhancements
- Architecture deep-dive
