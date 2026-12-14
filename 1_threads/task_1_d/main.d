import std.stdio;
import std.file;
import std.path;
import std.algorithm;
import std.array;
import std.datetime.stopwatch;
import std.parallelism;
import core.sync.mutex;
import std.string;
import core.sys.windows.windows;

struct FileResult
{
    string path;
    string content;
    string error;
}

// Чтение одного файла
FileResult processFile(string path)
{
    try
    {
        string content = readText(path);
        return FileResult(path, content, "");
    }
    catch (Exception e)
    {
        return FileResult(path, "", e.msg);
    }
}

// Поиск файлов в указанных папках
string[] collectFiles(string[] args)
{
    string[] files;

    foreach (arg; args)
    {
        if (!exists(arg))
        {
            writeln("Путь не найден: ", arg);
            continue;
        }

        if (isDir(arg))
        {
            foreach (entry; dirEntries(arg, SpanMode.depth))
            {
                if (entry.isFile &&
                    extension(entry.name).toLower() == ".txt")
                {
                    files ~= entry.name;
                }
            }
        }
        else
        {
            files ~= arg;
        }
    }

    sort(files);
    return files;
}

// Последовательная обработка файлов
FileResult[] processSequential(string[] files)
{
    FileResult[] results;

    foreach (path; files)
    {
        results ~= processFile(path);
    }

    return results;
}

// Параллельная обработка файлов
FileResult[] processParallel(string[] files)
{
    FileResult[] results;

    auto mutex = new Mutex();

    foreach (path; taskPool.parallel(files, 1))
    {
        auto result = processFile(path);

        mutex.lock();
        results ~= result;
        mutex.unlock();
    }

    return results;
}

// Поиск и вывод групп одинаковых файлов
void printGroups(FileResult[] results)
{
    bool[] printed;
    printed.length = results.length;

    size_t groupCount = 0;

    writeln("\nГруппы файлов с одинаковым содержимым:");

    foreach (i, first; results)
    {
        if (printed[i] || first.error.length > 0)
            continue;

        size_t[] group;
        group ~= i;

        foreach (j; i + 1 .. results.length)
        {
            if (!printed[j] &&
                results[j].error.length == 0 &&
                first.content == results[j].content)
            {
                group ~= j;
            }
        }

        if (group.length > 1)
        {
            groupCount++;

            writeln("\nГруппа ", groupCount, ":");

            foreach (index; group)
            {
                printed[index] = true;
                writeln("  ", results[index].path);
            }
        }
    }

    if (groupCount == 0)
    {
        writeln("Дубликаты не найдены.");
    }
}

// Вывод ошибок чтения
void printErrors(FileResult[] results)
{
    bool hasErrors = false;

    foreach (r; results)
    {
        if (r.error.length > 0)
        {
            if (!hasErrors)
                writeln("\nОшибки чтения:");

            hasErrors = true;

            writeln(r.path, " — ", r.error);
        }
    }
}

// Главная функция программы
void main(string[] args)
{
    SetConsoleOutputCP(65001);
    SetConsoleCP(65001);

    writeln("====================================");
    writeln(" ПАРАЛЛЕЛЬНЫЙ ПОИСК ДУБЛИКАТОВ");
    writeln("====================================");

    if (args.length < 2)
    {
        writeln("\nИспользование:");
        writeln("duplicates.exe <папка или файл>");
        writeln("\nПример:");
        writeln("duplicates.exe samples");

        return;
    }

    // Получаем список файлов
    auto inputArgs = args[1 .. $];

    auto files = collectFiles(inputArgs);

    if (files.length == 0)
    {
        writeln("\nФайлы для обработки не найдены.");
        return;
    }

    writeln("\nНайдено файлов: ", files.length);

    // Последовательная обработка
    StopWatch sw;

    sw.start();

    auto sequentialResults = processSequential(files);

    sw.stop();

    auto sequentialTime = sw.peek.total!"msecs";

    // Параллельная обработка
    sw.reset();

    sw.start();

    auto parallelResults = processParallel(files);

    sw.stop();

    auto parallelTime = sw.peek.total!"msecs";

    // Вывод времени выполнения
    writeln("\n====================================");
    writeln(" РЕЗУЛЬТАТЫ ПРОИЗВОДИТЕЛЬНОСТИ");
    writeln("====================================");

    writeln("Последовательная обработка: ",
        sequentialTime, " мс");

    writeln("Параллельная обработка: ",
        parallelTime, " мс");

    if (parallelTime > 0)
    {
        writefln("Ускорение: %.2f раза",
            cast(double) sequentialTime /
            cast(double) parallelTime);
    }
    else
    {
        writeln("Недостаточно данных для измерения ускорения.");
    }

    // Вывод найденных дубликатов
    writeln("\n====================================");

    printGroups(parallelResults);

    printErrors(parallelResults);

    writeln("\n====================================");
    writeln(" Обработка завершена.");
    writeln("====================================");
}
