import java.nio.file.Files
import java.nio.file.Path
import java.nio.file.Paths
import java.nio.charset.StandardCharsets
import java.time.LocalDateTime
import java.time.format.DateTimeFormatter

// Файл для хранения заметок
Path filePath = Paths.get("notes.txt")

// Формат даты и времени
DateTimeFormatter formatter =
        DateTimeFormatter.ofPattern("dd.MM.yyyy HH:mm:ss")

// Загрузка заметок из файла
List<String> notes = []

if (Files.exists(filePath)) {
    notes = Files.readAllLines(filePath, StandardCharsets.UTF_8)
}

// Ввод данных пользователя
Scanner scanner = new Scanner(System.in, "UTF-8")

// Функция сохранения всех заметок в файл
def saveNotes = {
    Files.write(
            filePath,
            notes,
            StandardCharsets.UTF_8
    )
}

// Функция получения текущей даты и времени
def getCurrentDate = {
    LocalDateTime.now().format(formatter)
}

// Функция проверки номера заметки
def getNoteIndex = {
    if (notes.isEmpty()) {
        println("Список заметок пуст.")
        return -1
    }

    print("Введите номер заметки: ")
    String input = scanner.nextLine().trim()

    try {
        int number = Integer.parseInt(input)

        if (number < 1 || number > notes.size()) {
            println("Ошибка: заметки с таким номером нет.")
            return -1
        }

        return number - 1

    } catch (NumberFormatException e) {
        println("Ошибка: необходимо ввести целое число.")
        return -1
    }
}

// Приветствие
println("====================================")
println("       КОНСОЛЬНЫЙ ЖУРНАЛ ЗАМЕТОК")
println("====================================")
println("Загружено заметок: ${notes.size()}")

// Основной цикл программы
while (true) {

    println()
    println("========== ГЛАВНОЕ МЕНЮ ==========")
    println("1. Добавить заметку")
    println("2. Просмотреть все заметки")
    println("3. Просмотреть отдельную заметку")
    println("4. Найти заметку")
    println("5. Изменить заметку")
    println("6. Выход")
    println("==================================")
    print("Выберите действие: ")

    String choice = scanner.nextLine().trim()

    switch (choice) {

        // 1. Добавление заметки
        case "1":

            println()
            print("Введите текст заметки: ")

            String text = scanner.nextLine().trim()

            if (text.isEmpty()) {
                println("Ошибка: заметка не может быть пустой!")
                break
            }

            String note = "[${getCurrentDate()}] ${text}"

            notes.add(note)
            saveNotes()

            println("Заметка успешно добавлена и сохранена!")
            break

        // 2. Просмотр всех заметок
        case "2":

            println()
            println("========== СПИСОК ЗАМЕТОК ==========")

            if (notes.isEmpty()) {
                println("Заметок пока нет.")
            } else {
                notes.eachWithIndex { note, index ->
                    println("${index + 1}. ${note}")
                }
            }

            println("====================================")
            break

        // 3. Просмотр отдельной заметки
        case "3":

            println()
            println("========== ПРОСМОТР ЗАМЕТКИ ==========")

            int index = getNoteIndex()

            if (index != -1) {
                println()
                println("Номер заметки: ${index + 1}")
                println("Содержимое:")
                println(notes[index])
            }

            println("======================================")
            break

        // 4. Поиск заметки
        case "4":

            println()
            print("Введите ключевое слово для поиска: ")

            String keyword = scanner.nextLine().trim()

            if (keyword.isEmpty()) {
                println("Ошибка: ключевое слово не может быть пустым!")
                break
            }

            List<Integer> results = []

            notes.eachWithIndex { note, index ->
                if (note.toLowerCase().contains(keyword.toLowerCase())) {
                    results.add(index)
                }
            }

            println()
            println("========== РЕЗУЛЬТАТЫ ПОИСКА ==========")

            if (results.isEmpty()) {
                println("По вашему запросу ничего не найдено.")
            } else {
                results.each { index ->
                    println("${index + 1}. ${notes[index]}")
                }

                println("Найдено заметок: ${results.size()}")
            }

            println("=======================================")
            break

        // 5. Изменение заметки
        case "5":

            println()
            println("========== РЕДАКТИРОВАНИЕ ЗАМЕТКИ ==========")

            int index = getNoteIndex()

            if (index != -1) {

                println("Текущая заметка:")
                println(notes[index])

                println()
                print("Введите новый текст заметки: ")

                String newText = scanner.nextLine().trim()

                if (newText.isEmpty()) {
                    println("Ошибка: новый текст не может быть пустым!")
                    break
                }

                String updatedNote =
                        "[${getCurrentDate()}] ${newText}"

                notes[index] = updatedNote

                saveNotes()

                println("Заметка успешно изменена!")
                println("Изменения сохранены в файл.")
            }

            println("============================================")
            break

        // 6. Завершение программы
        case "6":

            println()
            println("Работа программы завершена.")
            println("Все заметки сохранены в notes.txt.")

            scanner.close()
            return

        // Обработка неправильного выбора
        default:

            println("Ошибка: выберите пункт от 1 до 6.")
    }
}
