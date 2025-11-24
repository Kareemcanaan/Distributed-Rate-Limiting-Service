-module(rate_limiter_app).
-behaviour(application).

-export([start/2, stop/1]).

start(_StartType, _StartArgs) ->
    rate_limiter_sup:start_link().

stop(_State) ->
    ok.
