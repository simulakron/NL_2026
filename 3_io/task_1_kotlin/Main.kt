import java.io.File
import java.math.BigDecimal
import java.math.RoundingMode
import java.nio.charset.StandardCharsets
import java.text.Normalizer
import java.time.LocalDate
import java.time.format.DateTimeParseException

// Получение доступа к консоли
private val systemConsole = System.console()

// Резервное чтение, если программа запущена без консоли
private val fallbackReader = System.`in`.bufferedReader(
    StandardCharsets.UTF_8
)

// Чтение пользовательского ввода
fun readInput(): String {
    System.out.flush()

    return if (systemConsole != null) {
        systemConsole.readLine() ?: ""
    } else {
        fallbackReader.readLine() ?: ""
    }
}

// Модель одной записи о расходе
data class Expense(
    val date: LocalDate,
    val category: String,
    val amount: BigDecimal
)

// Нормализация текста
fun normalizeText(text: String): String {
    return Normalizer.normalize(
        text.trim().replace("\uFEFF", ""),
        Normalizer.Form.NFC
    )
}

// Чтение CSV-строки с поддержкой кавычек
fun parseCsvLine(line: String): List<String> {
    val result = mutableListOf<String>()
    val current = StringBuilder()
    var insideQuotes = false
    var i = 0

    while (i < line.length) {
        val char = line[i]

        when {
            char == '"' && insideQuotes &&
                i + 1 < line.length && line[i + 1] == '"' -> {
                current.append('"')
                i++
            }

            char == '"' -> insideQuotes = !insideQuotes

            char == ',' && !insideQuotes -> {
                result.add(current.toString().trim())
                current.clear()
            }

            else -> current.append(char)
        }

        i++
    }

    result.add(current.toString().trim())
    return result
}

// Чтение расходов из CSV-файла
fun readExpenses(file: File): List<Expense> {

    require(file.exists() && file.isFile) {
        "Файл ${file.path} не найден."
    }

    val lines = file.readLines(StandardCharsets.UTF_8)

    require(lines.isNotEmpty()) {
        "CSV-файл пуст."
    }

    val header = parseCsvLine(
        lines[0].removePrefix("\uFEFF")
    ).map {
        normalizeText(it).lowercase()
    }

    val dateIndex = header.indexOf("date")
    val categoryIndex = header.indexOf("category")
    val amountIndex = header.indexOf("amount")

    require(
        dateIndex >= 0 &&
        categoryIndex >= 0 &&
        amountIndex >= 0
    ) {
        "CSV-файл должен содержать столбцы: date, category, amount."
    }

    val expenses = mutableListOf<Expense>()

    for (i in 1 until lines.size) {

        if (lines[i].isBlank()) continue

        try {

            val fields = parseCsvLine(lines[i])

            require(
                fields.size > maxOf(
                    dateIndex,
                    categoryIndex,
                    amountIndex
                )
            ) {
                "Недостаточно столбцов."
            }

            val date = LocalDate.parse(
                normalizeText(fields[dateIndex])
            )

            val category = normalizeText(
                fields[categoryIndex]
            )

            val amount = BigDecimal(
                normalizeText(fields[amountIndex])
                    .replace(',', '.')
            )

            require(category.isNotBlank()) {
                "Категория не может быть пустой."
            }

            require(amount >= BigDecimal.ZERO) {
                "Сумма не может быть отрицательной."
            }

            expenses.add(
                Expense(date, category, amount)
            )

        } catch (e: Exception) {

            throw IllegalArgumentException(
                "Ошибка в строке ${i + 1}: ${e.message}"
            )
        }
    }

    return expenses
}

// Форматирование денежных значений
fun money(value: BigDecimal): String {
    return value.setScale(
        2,
        RoundingMode.HALF_UP
    ).toPlainString()
}

// Запрос даты
fun askDate(message: String): LocalDate? {

    while (true) {

        print(message)

        val input = readInput().trim()

        if (input.isEmpty()) return null

        try {

            return LocalDate.parse(input)

        } catch (e: DateTimeParseException) {

            println(
                "Неверный формат даты. Используйте ГГГГ-ММ-ДД."
            )
        }
    }
}

// Основная программа
fun main() {

    println("======================================")
    println("       АНАЛИЗ РАСХОДОВ ИЗ CSV")
    println("======================================")

    try {

        // Ввод имени CSV-файла
        print(
            "Введите имя CSV-файла (Enter = expenses.csv): "
        )

        val inputFileName = readInput()
            .trim()
            .ifEmpty { "expenses.csv" }

        val inputFile = File(inputFileName)

        // Чтение данных
        val allExpenses = readExpenses(inputFile)

        println("\nЗагружено записей: ${allExpenses.size}")

        // Выбор категории через номер
val categories = allExpenses
    .map { it.category }
    .distinct()
    .sorted()

println("\nВыберите категорию для анализа:")
println("0. Все категории")

categories.forEachIndexed { index, category ->
    println("${index + 1}. $category")
}

var selectedCategory = ""

while (true) {
    print("\nВведите номер категории: ")

    val choice = readInput().trim().toIntOrNull()

    if (choice == null) {
        println("Введите число.")
        continue
    }

    if (choice == 0) {
        selectedCategory = ""
        break
    }

    if (choice in 1..categories.size) {
        selectedCategory = categories[choice - 1]
        break
    }

    println("Такого номера нет. Попробуйте ещё раз.")
}

println("Выбрана категория: ${
    selectedCategory.ifEmpty { "Все категории" }
}")

        // Выбор периода
        println("\nУкажите период анализа.")
        println("Если дата не нужна, просто нажмите Enter.")

        val startDate = askDate(
            "Начальная дата (ГГГГ-ММ-ДД): "
        )

        val endDate = askDate(
            "Конечная дата (ГГГГ-ММ-ДД): "
        )

        // Проверка периода
        require(
            startDate == null ||
            endDate == null ||
            !startDate.isAfter(endDate)
        ) {
            "Начальная дата не может быть позже конечной."
        }

        // Фильтрация расходов
        val filteredExpenses = allExpenses.filter { expense ->

            val categoryMatches =
                selectedCategory.isEmpty() ||
                normalizeText(expense.category).equals(
                    selectedCategory,
                    ignoreCase = true
                )

            val startMatches =
                startDate == null ||
                !expense.date.isBefore(startDate)

            val endMatches =
                endDate == null ||
                !expense.date.isAfter(endDate)

            categoryMatches && startMatches && endMatches
        }

        // Проверка найденных записей
        println("\nПроверка категорий:")
        println("Введённая категория: [$selectedCategory]")

        allExpenses.map { it.category }
            .distinct()
            .forEach {
                println("Категория из CSV: [$it]")
            }

        println(
            "Найдено записей: ${filteredExpenses.size}"
        )

        require(filteredExpenses.isNotEmpty()) {
            "По заданным параметрам расходы не найдены."
        }

        // Вычисление общей суммы
        val total = filteredExpenses.fold(
            BigDecimal.ZERO
        ) { sum, expense ->
            sum.add(expense.amount)
        }

        // Вычисление среднего расхода
        val average = total.divide(
            BigDecimal(filteredExpenses.size),
            2,
            RoundingMode.HALF_UP
        )

        // Группировка расходов по категориям
        val categoryTotals = filteredExpenses
            .groupBy { it.category }
            .mapValues { (_, expenses) ->

                expenses.fold(
                    BigDecimal.ZERO
                ) { sum, expense ->
                    sum.add(expense.amount)
                }
            }
            .toSortedMap()

        // Формирование отчёта
        val report = buildString {

            appendLine("======================================")
            appendLine("          ОТЧЁТ ПО РАСХОДАМ")
            appendLine("======================================")

            appendLine("Входной файл: ${inputFile.name}")

            appendLine(
                "Количество записей: ${filteredExpenses.size}"
            )

            appendLine(
                "Категория: ${selectedCategory.ifEmpty { "Все категории" }}"
            )

            appendLine(
                "Начальная дата: ${startDate ?: "Не указана"}"
            )

            appendLine(
                "Конечная дата: ${endDate ?: "Не указана"}"
            )

            appendLine("--------------------------------------")
            appendLine("ОБЩАЯ СТАТИСТИКА")
            appendLine("--------------------------------------")

            appendLine(
                "Общая сумма расходов: ${money(total)}"
            )

            appendLine(
                "Средний расход: ${money(average)}"
            )

            appendLine()
            appendLine("РАСХОДЫ ПО КАТЕГОРИЯМ")
            appendLine("--------------------------------------")

            categoryTotals.forEach { (category, sum) ->
                appendLine("$category: ${money(sum)}")
            }

            appendLine("======================================")
        }

        // Вывод результатов в консоль
        println("\n$report")

        // Сохранение отчёта
        val outputFile = File("report.txt")

        outputFile.writeText(
            report,
            StandardCharsets.UTF_8
        )

        println(
            "Отчёт сохранён в файл: ${outputFile.absolutePath}"
        )

    } catch (e: Exception) {

        println("\nОШИБКА: ${e.message}")
    }

    println("\nПрограмма завершена.")
}
