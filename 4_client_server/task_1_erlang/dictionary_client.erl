-module(dictionary_client).

-export([start/0]).

-define(PORT, 5555).

%% Подключение к серверу
start() ->
    case gen_tcp:connect(
        "localhost",
        ?PORT,
        [binary, {packet, line}, {active, false}]
    ) of
        {ok, Socket} ->
            io:format("Connected to dictionary server!~n"),

            %% Получение приветствия
            receive_welcome(Socket, 2),

            client_loop(Socket);

        {error, Reason} ->
            io:format("Connection error: ~p~n", [Reason])
    end.

%% Чтение приветственного сообщения
receive_welcome(_Socket, 0) ->
    ok;
receive_welcome(Socket, N) ->
    case gen_tcp:recv(Socket, 0) of
        {ok, Data} ->
            io:put_chars(unicode:characters_to_list(Data)),
            receive_welcome(Socket, N - 1);
        _ ->
            ok
    end.

%% Цикл работы клиента
client_loop(Socket) ->
    Input = io:get_line("Enter command: "),

    case Input of
        eof ->
            gen_tcp:close(Socket),
            ok;

        _ ->
            Command = string:trim(Input),

            gen_tcp:send(
                Socket,
                unicode:characters_to_binary(Command ++ "\n")
            ),

            case gen_tcp:recv(Socket, 0) of
                {ok, Response} ->
                    io:put_chars(
                        unicode:characters_to_list(Response)
                    ),

                    case string:uppercase(Command) of
                        "QUIT" ->
                            gen_tcp:close(Socket),
                            ok;
                        _ ->
                            client_loop(Socket)
                    end;

                {error, Reason} ->
                    io:format("Receive error: ~p~n", [Reason]),
                    gen_tcp:close(Socket)
            end
    end.
