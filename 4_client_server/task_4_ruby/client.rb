require 'socket'

HOST = '127.0.0.1'
PORT = 3000

begin
  socket = TCPSocket.new(HOST, PORT)

  puts "Подключение к серверу успешно!"
  puts "Для завершения введи /exit."
  puts "Начинай общение."

  receiver = Thread.new do
    begin
      loop do
        message = socket.gets

        break if message.nil?

        message = message.force_encoding('UTF-8')

        if message.chomp == '/exit'
          puts "\nСервер завершил соединение."
          break
        end

        puts "\nСервер: #{message.chomp}"
      end
    rescue IOError, SystemCallError
      puts "\nСоединение с сервером потеряно."
    end
  end

  loop do
    print "Вы: "
    message = STDIN.gets

    break if message.nil?

    message = message.chomp

    if message == '/exit'
      socket.puts '/exit'
      puts "Отключение от сервера..."
      break
    end

    socket.puts message.encode('UTF-8')
  end

  receiver.kill
  receiver.join

  socket.close unless socket.closed?

rescue Errno::ECONNREFUSED
  puts "Ошибка: сервер не запущен или недоступен."
rescue Interrupt
  puts "\nКлиент завершил работу."
ensure
  socket.close if defined?(socket) && socket && !socket.closed?
end
