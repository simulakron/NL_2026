defmodule CalculatorServer do
  @port 4040

  # Запуск TCP-сервера
  def start do
    {:ok, server_socket} =
      :gen_tcp.listen(@port, [
        :binary,
        packet: :line,
        active: false,
        reuseaddr: true
      ])

    IO.puts("===================================")
    IO.puts(" TCP-сервер калькулятора запущен")
    IO.puts(" Порт: #{@port}")
    IO.puts(" Ожидание подключений...")
    IO.puts("===================================")

    accept_connections(server_socket)
  end

  # Прием новых подключений
  defp accept_connections(server_socket) do
    case :gen_tcp.accept(server_socket) do
      {:ok, client_socket} ->
        IO.puts("Клиент подключился!")

        spawn(fn ->
          handle_client(client_socket)
        end)

        accept_connections(server_socket)

      {:error, reason} ->
        IO.puts("Ошибка подключения: #{inspect(reason)}")
    end
  end

  # Обработка запросов клиента
  defp handle_client(socket) do
    case :gen_tcp.recv(socket, 0) do
      {:ok, data} ->
        expression = String.trim(data)

        if expression != "" do
          IO.puts("Получено выражение: #{expression}")

          result = calculate(expression)

          IO.puts("Результат: #{result}")

          :gen_tcp.send(socket, result <> "\n")
        end

        handle_client(socket)

      {:error, _reason} ->
        IO.puts("Клиент отключился.")
        :gen_tcp.close(socket)
    end
  end

  # Разбор и вычисление выражения
  defp calculate(expression) do
    case Code.string_to_quoted(expression) do
      {:ok, ast} ->
        case evaluate(ast) do
          {:ok, result} ->
            format_result(result)

          {:error, reason} ->
            "Ошибка: #{reason}"
        end

      {:error, _reason} ->
        "Ошибка: некорректное выражение"
    end
  end

  # Обработка чисел
  defp evaluate(number) when is_number(number) do
    {:ok, number}
  end

  # Сложение
  defp evaluate({:+, _, [a, b]}) do
    calculate_binary(a, b, &Kernel.+/2)
  end

  # Вычитание
  defp evaluate({:-, _, [a, b]}) do
    calculate_binary(a, b, &Kernel.-/2)
  end

  # Умножение
  defp evaluate({:*, _, [a, b]}) do
    calculate_binary(a, b, &Kernel.*/2)
  end

  # Деление
  defp evaluate({:/, _, [a, b]}) do
    case evaluate(b) do
      {:ok, 0} ->
        {:error, "деление на ноль"}

      {:ok, divisor} ->
        case evaluate(a) do
          {:ok, number} ->
            {:ok, number / divisor}

          error ->
            error
        end

      error ->
        error
    end
  end

  # Унарный плюс
  defp evaluate({:+, _, [a]}) do
    evaluate(a)
  end

  # Унарный минус
  defp evaluate({:-, _, [a]}) do
    case evaluate(a) do
      {:ok, number} -> {:ok, -number}
      error -> error
    end
  end

  # Запрет остальных конструкций
  defp evaluate(_ast) do
    {:error, "недопустимая операция или выражение"}
  end

  # Выполнение бинарной операции
  defp calculate_binary(a, b, operation) do
    with {:ok, left} <- evaluate(a),
         {:ok, right} <- evaluate(b) do
      {:ok, operation.(left, right)}
    end
  end

  # Форматирование результата
  defp format_result(result) when is_integer(result) do
    Integer.to_string(result)
  end

  defp format_result(result) when is_float(result) do
    :erlang.float_to_binary(result, [:short])
  end
end

# Запуск сервера
CalculatorServer.start()
