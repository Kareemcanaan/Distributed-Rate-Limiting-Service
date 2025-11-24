-module(rate_limiter_sup).
-behaviour(supervisor).

-export([start_link/0]).
-export([init/1]).

-define(SERVER, ?MODULE).

start_link() ->
    supervisor:start_link({local, ?SERVER}, ?MODULE, []).

init([]) ->
    SupFlags = #{strategy => rest_for_one,
                 intensity => 10,
                 period => 5},
    
    %% rest_for_one: if ets_heir crashes, limiter restarts too
    %% if limiter crashes, ets_heir keeps running (preserves data)
    ChildSpecs = [
        #{id => ets_heir,
          start => {ets_heir, start_link, []},
          restart => permanent,
          shutdown => 5000,
          type => worker,
          modules => [ets_heir]},
        
        #{id => limiter,
          start => {limiter, start_link, []},
          restart => permanent,
          shutdown => 5000,
          type => worker,
          modules => [limiter]}
    ],
    
    {ok, {SupFlags, ChildSpecs}}.
