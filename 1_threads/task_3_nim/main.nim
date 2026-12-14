import os
import strutils
import locks
import cpuinfo

# Структура данных для каждого потока
type
  ThreadData = object
    numbers: ptr UncheckedArray[int]
    results: ptr UncheckedArray[uint64]
    firstIndex: int
    lastIndex: int
    lock: ptr Lock

# Функция вычисления факториала
proc factorial(n: int): uint64 =
  var value: uint64 = 1

  for i in 2..n:
    value *= uint64(i)

  result = value

# Функция, выполняемая отдельным потоком
proc calculate(data: ThreadData) {.thread.} =
  for i in data.firstIndex..<data.lastIndex:
    let answer = factorial(data.numbers[i])

    # Синхронизация доступа к общей памяти
    acquire(data.lock[])
    data.results[i] = answer
    release(data.lock[])

# Главная программа
when isMainModule:

  echo "=========================================="
  echo " PARALLEL FACTORIAL CALCULATOR"
  echo "=========================================="

  # Ввод количества чисел
  echo "Введите количество чисел:"
  let count = parseInt(readLine(stdin))

  if count <= 0:
    echo "Ошибка: количество должно быть больше нуля."
    quit(1)

  # Выделение общей памяти
  let numbers = cast[ptr UncheckedArray[int]](
    allocShared0(sizeof(int) * count)
  )

  let results = cast[ptr UncheckedArray[uint64]](
    allocShared0(sizeof(uint64) * count)
  )

  # Ввод чисел
  for i in 0..<count:
    echo "Введите число ", i + 1, ":"
    let n = parseInt(readLine(stdin))

    if n < 0 or n > 20:
      echo "Ошибка: допускаются числа от 0 до 20."
      deallocShared(numbers)
      deallocShared(results)
      quit(1)

    numbers[i] = n

  # Определение количества потоков
  let threadCount = min(count, max(1, countProcessors()))

  echo ""
  echo "Количество используемых потоков: ", threadCount

  # Инициализация блокировки
  var lock: Lock
  initLock(lock)

  # Создание потоков
  var threads = newSeq[Thread[ThreadData]](threadCount)
  var threadData = newSeq[ThreadData](threadCount)

  # Распределение элементов между потоками
  let chunkSize = (count + threadCount - 1) div threadCount

  for i in 0..<threadCount:
    let first = i * chunkSize
    let last = min(first + chunkSize, count)

    threadData[i] = ThreadData(
      numbers: numbers,
      results: results,
      firstIndex: first,
      lastIndex: last,
      lock: addr lock
    )

    createThread(threads[i], calculate, threadData[i])

  # Ожидание завершения потоков
  joinThreads(threads)

  # Вывод результатов в исходном порядке
  echo ""
  echo "=========================================="
  echo " РЕЗУЛЬТАТЫ ВЫЧИСЛЕНИЙ"
  echo "=========================================="

  for i in 0..<count:
    echo numbers[i], "! = ", results[i]

  # Освобождение ресурсов
  deinitLock(lock)
  deallocShared(numbers)
  deallocShared(results)

  echo ""
  echo "Все вычисления завершены!"
