@echo off
setlocal

if "%1"=="test" (
    escript tests\integration_test.erl
) else if "%1"=="examples" (
    echo Running all examples...
    echo.
    escript examples\basic_rate_limiting.erl
    echo.
    escript examples\fault_tolerance_demo.erl
    echo.
    escript examples\hot_reload_demo.erl
) else if "%1"=="example" (
    if "%2"=="basic" (
        escript examples\basic_rate_limiting.erl
    ) else if "%2"=="fault-tolerance" (
        escript examples\fault_tolerance_demo.erl
    ) else if "%2"=="hot-reload" (
        escript examples\hot_reload_demo.erl
    ) else if "%2"=="distributed" (
        escript examples\distributed_node.erl
    ) else (
        echo Unknown example: %2
        echo Available: basic, fault-tolerance, hot-reload, distributed
    )
) else if "%1"=="load" (
    escript tests\load_test.erl
) else if "%1"=="benchmark" (
    escript tests\integration_test.erl
) else if "%1"=="compile" (
    escript rebar3 compile
) else if "%1"=="shell" (
    escript rebar3 shell
) else if "%1"=="version" (
    echo Rate Limiter v0.1.0
    echo Erlang/OTP 28.1.1
) else if "%1"=="help" (
    call :print_help
) else if "%1"=="" (
    call :print_help
) else (
    echo Unknown command: %1
    echo.
    call :print_help
)

goto :eof

:print_help
echo.
echo Rate Limiter - Distributed Hot-Reloadable Rate Limiting Service
echo.
echo Usage: rate_limiter ^<command^>
echo.
echo Commands:
echo   test                    Run integration tests
echo   examples                Run all examples
echo   example ^<name^>          Run specific example
echo     - basic               Basic rate limiting
echo     - fault-tolerance     Fault tolerance demo
echo     - hot-reload          Hot code reloading
echo     - distributed         Distributed node
echo   load                    Run load test
echo   benchmark               Run performance benchmarks
echo   compile                 Compile the project
echo   shell                   Start interactive shell
echo   version                 Show version
echo   help                    Show this help
echo.
echo Examples:
echo   rate_limiter test
echo   rate_limiter example basic
echo   rate_limiter load
echo.
goto :eof
