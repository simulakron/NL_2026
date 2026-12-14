require 'socket'

HOST = '0.0.0.0'
PORT = 3000

server = TCPServer.new(HOST, PORT)

puts "TCP-сервер запущен!"
puts "Ожидание подключения клиента..."
puts "Порт: #{PORT}"

loop do
  client = server.accept

  puts "\nКлиент подключился: #{client.peeraddr[2]}"
  puts "Для завершения введи /exit."

  receiver = Thread.new do
    begin
      loop do
        message = client.gets

        break if message.nil?

        message = message.force_encoding('UTF-8')

        if message.chomp == '/exit'
          break
        end

        puts "\nКлиент: #{message.chomp}"
      end
    rescue IOError, SystemCallError
    ensure
      puts "\nКлиент отключился."
    end
  end

  begin
    loop do
      print "Сервер: "
      message = STDIN.gets

      break if message.nil?

      message = message.chomp

      if message == '/exit'
        client.puts '/exit'
        break
      end

      client.puts message.encode('UTF-8')
    end
  rescue IOError, SystemCallError
    puts "\nОшибка соединения."
  ensure
    receiver.kill
    receiver.join
    client.close unless client.closed?
  end

  puts "\nОжидание нового подключения клиента..."
end
