-module(ets_heir).
-behaviour(gen_server).

%% API
-export([start_link/0, create_table/2, get_table/1]).

%% gen_server callbacks
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2, code_change/3]).

-define(SERVER, ?MODULE).

-record(state, {
    tables :: #{atom() => ets:tid()}
}).

%%%===================================================================
%%% API
%%%===================================================================

start_link() ->
    gen_server:start_link({local, ?SERVER}, ?MODULE, [], []).

%% Create or retrieve an ETS table with this process as heir
create_table(Name, Options) ->
    gen_server:call(?SERVER, {create_table, Name, Options}).

%% Get existing table
get_table(Name) ->
    gen_server:call(?SERVER, {get_table, Name}).

%%%===================================================================
%%% gen_server callbacks
%%%===================================================================

init([]) ->
    io:format("[ETS Heir] Started - will preserve tables across crashes~n"),
    {ok, #state{tables = #{}}}.

handle_call({create_table, Name, Options}, _From, State = #state{tables = Tables}) ->
    case maps:get(Name, Tables, undefined) of
        undefined ->
            %% Create new table with this process as heir
            HeirOptions = [{heir, self(), Name} | Options],
            Table = ets:new(Name, HeirOptions),
            io:format("[ETS Heir] Created table ~p (tid: ~p)~n", [Name, Table]),
            {reply, {ok, Table}, State#state{tables = Tables#{Name => Table}}};
        Table ->
            %% Table already exists
            {reply, {ok, Table}, State}
    end;

handle_call({get_table, Name}, _From, State = #state{tables = Tables}) ->
    Result = case maps:get(Name, Tables, undefined) of
        undefined -> {error, not_found};
        Table -> {ok, Table}
    end,
    {reply, Result, State};

handle_call(_Request, _From, State) ->
    {reply, ok, State}.

handle_cast(_Msg, State) ->
    {noreply, State}.

%% This is called when a process that owns a table dies
handle_info({'ETS-TRANSFER', Table, _FromPid, Name}, State = #state{tables = Tables}) ->
    io:format("[ETS Heir] *** TABLE INHERITED *** ~p (tid: ~p) - data preserved!~n", [Name, Table]),
    {noreply, State#state{tables = Tables#{Name => Table}}};

handle_info(_Info, State) ->
    {noreply, State}.

terminate(_Reason, _State) ->
    ok.

code_change(_OldVsn, State, _Extra) ->
    {ok, State}.
