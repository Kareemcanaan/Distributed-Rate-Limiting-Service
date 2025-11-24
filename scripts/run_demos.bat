@echo off
echo ========================================
echo Rate Limiter Examples
echo ========================================
echo.

echo Compiling project...
escript rebar3 compile
echo.

echo ========================================
echo Example 1: Basic Rate Limiting
echo ========================================
escript examples/basic_rate_limiting.erl
echo.
echo Press any key to continue...
pause > nul
echo.

echo ========================================
echo Example 2: Fault Tolerance
echo ========================================
escript examples/fault_tolerance_demo.erl
echo.
echo Press any key to continue...
pause > nul
echo.

echo ========================================
echo Example 3: Hot Code Reloading
echo ========================================
escript examples/hot_reload_demo.erl
echo.

echo ========================================
echo ALL EXAMPLES COMPLETE!
echo ========================================
echo.
echo Next steps:
echo   1. Run 'escript rebar3 shell' for interactive mode
echo   2. Run 'escript tests/load_test.erl' for load testing
echo   3. Run 'escript tests/integration_test.erl' for full test suite
echo.
pause
