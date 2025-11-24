@echo off
echo ========================================
echo Rate Limiter Setup
echo ========================================
echo.

echo Adding Erlang to PATH...
set PATH=%PATH%;C:\Program Files\Erlang OTP\bin
echo.

echo Compiling project...
escript rebar3 compile
echo.

if %ERRORLEVEL% EQU 0 (
    echo ========================================
    echo Setup Complete!
    echo ========================================
    echo.
    echo Quick start:
    echo   rate_limiter test              - Run tests
    echo   rate_limiter examples          - Run all examples
    echo   rate_limiter example basic     - Run basic example
    echo   rate_limiter help              - Show all commands
    echo.
    echo Or use make:
    echo   make test                      - Run integration tests
    echo   make examples                  - Run all examples
    echo   make shell                     - Interactive shell
    echo.
    echo See docs/QUICKSTART.md for more details
    echo.
) else (
    echo ========================================
    echo Setup Failed
    echo ========================================
    echo.
    echo Please check that Erlang is installed correctly
    echo.
)

pause
