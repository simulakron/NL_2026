import Foundation
import Dispatch

// MARK: - Хранилище результатов

final class ResultsBox: @unchecked Sendable {

    private var results: [Int]
    private let lock = NSLock()

    init(count: Int) {
        results = Array(repeating: 0, count: count)
    }

    // Безопасная запись результата
    func set(_ value: Int, at index: Int) {
        lock.lock()
        defer { lock.unlock() }

        results[index] = value
    }

    // Получение всех результатов
    func getResults() -> [Int] {
        lock.lock()
        defer { lock.unlock() }

        return results
    }
}

// MARK: - Подсчёт слов

func countWords(in text: String) -> Int {
    return text.split(whereSeparator: { $0.isWhitespace }).count
}

// MARK: - Измерение времени

func getElapsedTime(start: DispatchTime,
                    end: DispatchTime) -> Double {

    let nanoseconds =
        end.uptimeNanoseconds - start.uptimeNanoseconds

    return Double(nanoseconds) / 1_000_000
}

// MARK: - Главная программа

print("========================================")
print("       ПАРАЛЛЕЛЬНЫЙ ПОДСЧЁТ СЛОВ")
print("========================================")

// Получение количества строк

print("\nВведите количество строк:")

guard let input = readLine(),
      let numberOfLines = Int(input),
      numberOfLines > 0 else {

    print("Ошибка: введите положительное целое число.")
    exit(1)
}

// Ввод текстовых строк

var lines: [String] = []

print("\nВведите текстовые строки:")

for i in 0..<numberOfLines {

    print("Строка \(i + 1): ", terminator: "")

    let text = readLine() ?? ""
    lines.append(text)
}

// ========================================
// 1. ПОСЛЕДОВАТЕЛЬНАЯ ОБРАБОТКА
// ========================================

let sequentialStart = DispatchTime.now()

var sequentialResults: [Int] = []

for line in lines {

    let words = countWords(in: line)
    sequentialResults.append(words)
}

let sequentialTotal = sequentialResults.reduce(0, +)

let sequentialEnd = DispatchTime.now()

let sequentialTime = getElapsedTime(
    start: sequentialStart,
    end: sequentialEnd
)

// ========================================
// 2. ПАРАЛЛЕЛЬНАЯ ОБРАБОТКА
// ========================================

let parallelStart = DispatchTime.now()

let parallelResults = ResultsBox(count: numberOfLines)

// Распределение строк между параллельными задачами

DispatchQueue.concurrentPerform(
    iterations: numberOfLines
) { index in

    let words = countWords(in: lines[index])

    parallelResults.set(words, at: index)
}

// Получение результатов

let parallelValues = parallelResults.getResults()

let parallelTotal = parallelValues.reduce(0, +)

let parallelEnd = DispatchTime.now()

let parallelTime = getElapsedTime(
    start: parallelStart,
    end: parallelEnd
)

// ========================================
// 3. ВЫВОД ПОСЛЕДОВАТЕЛЬНЫХ РЕЗУЛЬТАТОВ
// ========================================

print("\n========================================")
print("       ПОСЛЕДОВАТЕЛЬНАЯ ОБРАБОТКА")
print("========================================")

for i in 0..<numberOfLines {

    print("Строка \(i + 1): \(sequentialResults[i]) слов")
}

print("----------------------------------------")
print("Общее количество слов: \(sequentialTotal)")

print(String(
    format: "Время выполнения: %.6f мс",
    sequentialTime
))

print(String(
    format: "Время выполнения: %.3f мкс",
    sequentialTime * 1000
))

// ========================================
// 4. ВЫВОД ПАРАЛЛЕЛЬНЫХ РЕЗУЛЬТАТОВ
// ========================================

print("\n========================================")
print("         ПАРАЛЛЕЛЬНАЯ ОБРАБОТКА")
print("========================================")

for i in 0..<numberOfLines {

    print("Строка \(i + 1): \(parallelValues[i]) слов")
}

print("----------------------------------------")
print("Общее количество слов: \(parallelTotal)")

print(String(
    format: "Время выполнения: %.6f мс",
    parallelTime
))

print(String(
    format: "Время выполнения: %.3f мкс",
    parallelTime * 1000
))

// ========================================
// 5. СРАВНЕНИЕ РЕЗУЛЬТАТОВ
// ========================================

print("\n========================================")
print("             СРАВНЕНИЕ")
print("========================================")

if sequentialTotal == parallelTotal &&
   sequentialResults == parallelValues {

    print("Проверка пройдена!")
    print("Результаты последовательной и")
    print("параллельной обработки совпадают.")

} else {

    print("Ошибка! Результаты не совпадают.")
}

print("----------------------------------------")

print("Всего обработано строк: \(numberOfLines)")
print("Всего найдено слов: \(sequentialTotal)")

print(String(
    format: "Последовательное время: %.6f мс",
    sequentialTime
))

print(String(
    format: "Параллельное время: %.6f мс",
    parallelTime
))

// Вычисление ускорения

if parallelTime > 0 {

    let speedup = sequentialTime / parallelTime

    print(String(
        format: "Отношение времени: %.2f",
        speedup
    ))

    if speedup > 1 {
        print("Параллельная обработка быстрее.")
    } else if speedup < 1 {
        print("Последовательная обработка быстрее.")
    } else {
        print("Время выполнения практически одинаковое.")
    }
}

print("========================================")
print("          ПРОГРАММА ЗАВЕРШЕНА")
print("========================================")
