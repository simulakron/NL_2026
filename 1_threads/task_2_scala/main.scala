import scala.concurrent._
import scala.concurrent.duration._
import scala.concurrent.ExecutionContext.Implicits.global
import scala.util.Random

object main {

  def main(args: Array[String]): Unit = {

    // Размер массива
    val arraySize = 50000000

    // Количество параллельных частей
    val numberOfThreads =
      Runtime.getRuntime.availableProcessors()

    // Создание массива случайных чисел
    val random = new Random()

    val array = Array.fill(arraySize) {
      random.nextInt(1000000)
    }

    println("Параллельный поиск максимального элемента")
    println("------------------------------------------")
    println(s"Размер массива: $arraySize")
    println(s"Количество потоков: $numberOfThreads")

    // 1. Последовательный поиск максимума
    val startSequential = System.nanoTime()

    val sequentialMax = array.max
    val sequentialPosition = array.indexOf(sequentialMax)

    val endSequential = System.nanoTime()

    val sequentialTime =
      (endSequential - startSequential) / 1000000.0

    // 2. Параллельный поиск максимума
    val startParallel = System.nanoTime()

    // Разделение массива на части
    val chunkSize =
      (array.length + numberOfThreads - 1) / numberOfThreads

    val tasks = (0 until numberOfThreads).map { threadNumber =>

      Future {
        val start = threadNumber * chunkSize
        val end = math.min(start + chunkSize, array.length)

        if (start < end) {
          var localMax = array(start)
          var localPosition = start

          for (i <- start until end) {
            if (array(i) > localMax) {
              localMax = array(i)
              localPosition = i
            }
          }

          (localMax, localPosition)
        } else {
          (Int.MinValue, -1)
        }
      }
    }

    // Ожидание завершения всех задач
    val results = Await.result(
      Future.sequence(tasks),
      Duration.Inf
    )

    // Объединение локальных максимумов
    val parallelResult = results.maxBy(_._1)

    val parallelMax = parallelResult._1
    val parallelPosition = parallelResult._2

    val endParallel = System.nanoTime()

    val parallelTime =
      (endParallel - startParallel) / 1000000.0

    // 3. Вывод результатов
    println()
    println("РЕЗУЛЬТАТЫ ПОИСКА")
    println("------------------------------------------")

    println(s"Последовательный максимум: $sequentialMax")
    println(s"Позиция элемента: $sequentialPosition")
    println(f"Время поиска: $sequentialTime%.3f мс")

    println()

    println(s"Параллельный максимум: $parallelMax")
    println(s"Позиция элемента: $parallelPosition")
    println(f"Время поиска: $parallelTime%.3f мс")

    println()
    println("------------------------------------------")

    // 4. Сравнение результатов
    if (sequentialMax == parallelMax) {
      println("Проверка: результаты совпадают!")
    } else {
      println("Ошибка: результаты не совпадают!")
    }

    // 5. Сравнение времени
    if (parallelTime > 0) {
      val speedup = sequentialTime / parallelTime

      println(f"Ускорение: $speedup%.2f раз")
    }
  }
}
