-module(limiter).
-behaviour(gen_server).

%% API
-export([start_link/0, check_request/1, get_stats/1]).

%% gen_server callbacks
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2, code_change/3]).

-define(SERVER, ?MODULE).
-define(TABLE, rate_limiter_buckets).

%% Token Bucket Algorithm Parameters
%% Day 3: These will be hot-reloadable
-define(MAX_TOKENS, 10).
-define(REFILL_RATE, 10). % tokens per second
-define(REFILL_INTERVAL, 1000). % milliseconds

-record(state, {
    table :: ets:tid()
}).

%%%===================================================================
%%% API
%%%===================================================================

start_link() ->
    gen_server:start_link({local, ?SERVER}, ?MODULE, [], []).

%% Day 1: Core function - check if request is allowed
check_request(UserId) ->
    gen_server:call(?SERVER, {check_request, UserId}).

%% Helper to see current token count
get_stats(UserId) ->
    gen_server:call(?SERVER, {get_stats, UserId}).

%%%===================================================================
%%% gen_server callbacks
%%%===================================================================

init([]) ->
    %% Use heir process to preserve data across crashes
    {ok, Table} = ets_heir:create_table(?TABLE, [set, public, named_table, {read_concurrency, true}]),
    
    io:format("[Limiter] Started with ETS table ~p~n", [Table]),
    io:format("[Limiter] Rate limit: ~p requests/sec (max ~p tokens)~n", [?REFILL_RATE, ?MAX_TOKENS]),
    
    %% Start refill timer
    erlang:send_after(?REFILL_INTERVAL, self(), refill_tokens),
    
    {ok, #state{table = Table}}.

handle_call({check_request, UserId}, _From, State) ->
    Now = erlang:monotonic_time(millisecond),
    
    %% Get or initialize bucket
    {Tokens, LastUpdate} = case ets:lookup(?TABLE, UserId) of
        [] -> 
            {?MAX_TOKENS, Now};
        [{UserId, T, LU}] -> 
            {T, LU}
    end,
    
    %% Token bucket algorithm
    TimePassed = Now - LastUpdate,
    TokensToAdd = (TimePassed * ?REFILL_RATE) div 1000,
    CurrentTokens = min(?MAX_TOKENS, Tokens + TokensToAdd),
    
    if
        CurrentTokens >= 1 ->
            %% Allow request, consume token
            ets:insert(?TABLE, {UserId, CurrentTokens - 1, Now}),
            {reply, {allow, CurrentTokens - 1}, State};
        true ->
            %% Deny request
            ets:insert(?TABLE, {UserId, CurrentTokens, Now}),
            {reply, {deny, CurrentTokens}, State}
    end;

handle_call({get_stats, UserId}, _From, State) ->
    Result = case ets:lookup(?TABLE, UserId) of
        [] -> {ok, ?MAX_TOKENS};
        [{UserId, Tokens, _}] -> {ok, Tokens}
    end,
    {reply, Result, State};

handle_call(_Request, _From, State) ->
    {reply, ok, State}.

handle_cast(_Msg, State) ->
    {noreply, State}.

handle_info(refill_tokens, State) ->
    %% Periodic refill (alternative to per-request calculation)
    erlang:send_after(?REFILL_INTERVAL, self(), refill_tokens),
    {noreply, State};

handle_info(_Info, State) ->
    {noreply, State}.

terminate(_Reason, _State) ->
    ok.

%% Day 3: Hot code reloading happens here
code_change(_OldVsn, State, _Extra) ->
    {ok, State}.
