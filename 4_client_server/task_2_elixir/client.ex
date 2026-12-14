defmodule CalculatorClient do
  @server_ip {127, 0, 0, 1}
  @port 4040

  # Подключение к серверу
  def start do
    case :gen_tcp.connect(@server_ip, @port, [
      :binary,
      packet: :line,
      active: false
    ]) do
      {:ok, socket} ->
        IO.puts("===================================")
        IO.puts(" Клиент калькулятора")
        IO.puts(" Подключение успешно!")
        IO.puts(" Введите выражение (или exit для выхода)")
        IO.puts("===================================")

        input_loop(socket)

      {:error, reason} ->
        IO.puts("Не удалось подключиться к серверу!")
        IO.puts("Причина: #{inspect(reason)}")
        IO.puts("Убедитесь, что сервер запущен.")
    end
  end

  # Цикл ввода выражений
  defp input_loop(socket) do
    expression = IO.gets("\nВведите выражение: ")

    case expression do
      nil ->
        :gen_tcp.close(socket)

      input ->
        input = String.trim(input)

        cond do
          input == "exit" ->
            IO.puts("Отключение от сервера...")
            :gen_tcp.close(socket)

          input == "" ->
            input_loop(socket)

          true ->
            send_expression(socket, input)
            input_loop(socket)
        end
    end
  end

  # Отправка запроса и получение ответа
  defp send_expression(socket, expression) do
    case :gen_tcp.send(socket, expression <> "\n") do
      :ok ->
        case :gen_tcp.recv(socket, 0) do
          {:ok, response} ->
            IO.puts("Ответ сервера: #{String.trim(response)}")

          {:error, reason} ->
            IO.puts("Ошибка получения ответа: #{inspect(reason)}")
        end

      {:error, reason} ->
        IO.puts("Ошибка отправки: #{inspect(reason)}")
    end
  end
end

# Запуск клиента
CalculatorClient.start()
