print("======================================")
print("       ФИЛЬТРАЦИЯ СТРОК ФАЙЛА")
print("======================================")

-- Ввод имени исходного файла
io.write("Введите имя исходного файла: ")
local inputFileName = io.read("*l")

-- Открытие исходного файла
local inputFile, errorMessage = io.open(inputFileName, "r")

if not inputFile then
    print("Ошибка! Не удалось открыть исходный файл.")
    print("Причина: " .. tostring(errorMessage))
    os.exit()
end

-- Выбор условия фильтрации
print("\nВыберите условие фильтрации:")
print("1 - Строка содержит указанное слово")
print("2 - Строка начинается с указанного символа")

io.write("Ваш выбор: ")
local choice = io.read("*l")

if choice ~= "1" and choice ~= "2" then
    print("Ошибка! Необходимо выбрать 1 или 2.")
    inputFile:close()
    os.exit()
end

-- Ввод условия фильтрации
if choice == "1" then
    io.write("Введите слово для поиска: ")
else
    io.write("Введите символ или начало строки: ")
end

local condition = io.read("*l")

if condition == "" then
    print("Ошибка! Условие фильтрации не может быть пустым.")
    inputFile:close()
    os.exit()
end

-- Ввод имени выходного файла
io.write("Введите имя выходного файла: ")
local outputFileName = io.read("*l")

-- Открытие выходного файла
local outputFile, outputError = io.open(outputFileName, "w")

if not outputFile then
    print("Ошибка! Не удалось создать выходной файл.")
    print("Причина: " .. tostring(outputError))
    inputFile:close()
    os.exit()
end

print("\nРезультаты фильтрации:")
print("--------------------------------------")

local count = 0

-- Чтение исходного файла построчно
for line in inputFile:lines() do

    local match = false

    -- Проверка условия фильтрации
    if choice == "1" then
        -- Поиск слова внутри строки
        match = string.find(line, condition, 1, true) ~= nil

    elseif choice == "2" then
        -- Проверка начала строки
        match = string.sub(line, 1, #condition) == condition
    end

    -- Запись подходящих строк
    if match then
        print(line)
        outputFile:write(line .. "\n")
        count = count + 1
    end
end

-- Закрытие файлов
inputFile:close()
outputFile:close()

print("--------------------------------------")
print("Фильтрация завершена!")
print("Количество найденных строк: " .. count)
print("Результат сохранен в файле: " .. outputFileName)
