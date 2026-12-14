-module(dictionary_server).

-export([start/0, stop/0]).

-define(PORT, 5555).

%% Запуск сервера
start() ->
    case ets:whereis(dictionary) of
        undefined ->
            ets:new(dictionary, [named_table, public, set,
                                 {read_concurrency, true}]),
            init_dictionary();
        _ ->
            ok
    end,

    case gen_tcp:listen(?PORT, [
        binary,
        {packet, line},
        {active, false},
        {reuseaddr, true}
    ]) of
        {ok, ListenSocket} ->
            io:format("Dictionary server started on port ~p~n",
                      [?PORT]),
            accept_clients(ListenSocket);
        {error, Reason} ->
            io:format("Server error: ~p~n", [Reason])
    end.

%% Начальный словарь
init_dictionary() ->
    ets:insert(dictionary, [
        {"erlang", "Functional programming language"},
        {"tcp", "Transmission Control Protocol"},
        {"server", "A program that provides services to clients"},
        {"client", "A program that requests services from a server"},
        {"computer", "An electronic computing device"}
    ]).

%% Ожидание подключений
accept_clients(ListenSocket) ->
    case gen_tcp:accept(ListenSocket) of
        {ok, Socket} ->
            spawn(fun() -> handle_client(Socket) end),
            accept_clients(ListenSocket);
        {error, closed} ->
            ok;
        {error, Reason} ->
            io:format("Accept error: ~p~n", [Reason]),
            accept_clients(ListenSocket)
    end.

%% Обработка клиента
handle_client(Socket) ->
    gen_tcp:send(Socket,
        unicode:characters_to_binary(
            "Welcome to Dictionary Server!\n"
            "Commands: GET, ADD, CHECK, LIST, QUIT\n"
        )),
    client_loop(Socket).

client_loop(Socket) ->
    case gen_tcp:recv(Socket, 0) of
        {ok, Data} ->
            Line = string:trim(
                unicode:characters_to_list(Data)
            ),

            case process_command(Line) of
                {continue, Response} ->
                    gen_tcp:send(Socket,
                        unicode:characters_to_binary(
                            Response ++ "\n"
                        )),
                    client_loop(Socket);

                {stop, Response} ->
                    gen_tcp:send(Socket,
                        unicode:characters_to_binary(
                            Response ++ "\n"
                        )),
                    gen_tcp:close(Socket)
            end;

        {error, closed} ->
            io:format("Client disconnected~n"),
            ok;

        {error, Reason} ->
            io:format("Client error: ~p~n", [Reason]),
            gen_tcp:close(Socket)
    end.

%% Обработка команд
process_command("QUIT") ->
    {stop, "Goodbye!"};

process_command(Line) ->
    case string:split(Line, " ", leading) of
        [Command, Argument] ->
            process_request(
                string:uppercase(Command),
                string:trim(Argument)
            );

        [Command] ->
            case string:uppercase(Command) of
                "LIST" ->
                    list_words();
                "GET" ->
                    {continue, "Usage: GET word"};
                "ADD" ->
                    {continue, "Usage: ADD word | definition"};
                "CHECK" ->
                    {continue, "Usage: CHECK word"};
                _ ->
                    {continue, "Unknown command"}
            end;

        _ ->
            {continue, "Invalid command"}
    end.

%% Получение определения
process_request("GET", Word) ->
    case ets:lookup(dictionary, Word) of
        [{Word, Definition}] ->
            {continue, "Definition: " ++ Definition};
        [] ->
            {continue, "Word not found"}
    end;

%% Проверка существования слова
process_request("CHECK", Word) ->
    case ets:member(dictionary, Word) of
        true ->
            {continue, "Word exists"};
        false ->
            {continue, "Word does not exist"}
    end;

%% Добавление нового слова
process_request("ADD", Argument) ->
    case string:split(Argument, "|", leading) of
        [Word, Definition] ->
            CleanWord = string:trim(Word),
            CleanDefinition = string:trim(Definition),

            case CleanWord =/= "" andalso
                 CleanDefinition =/= "" of
                true ->
                    case ets:insert_new(
                        dictionary,
                        {CleanWord, CleanDefinition}
                    ) of
                        true ->
                            {continue, "Word added successfully"};
                        false ->
                            {continue, "Word already exists"}
                    end;
                false ->
                    {continue, "Invalid word or definition"}
            end;

        _ ->
            {continue, "Usage: ADD word | definition"}
    end;

%% Неизвестная команда
process_request(_, _) ->
    {continue, "Unknown command"}.

%% Вывод всех слов
list_words() ->
    Words = ets:tab2list(dictionary),
    SortedWords = lists:sort(Words),

    Text = lists:map(
        fun({Word, Definition}) ->
            Word ++ " - " ++ Definition
        end,
        SortedWords
    ),

    {continue, string:join(Text, "; ")}.


%% Остановка сервера
stop() ->
    case ets:whereis(dictionary) of
        undefined ->
            ok;
        _ ->
            ets:delete(dictionary),
            ok
    end.
