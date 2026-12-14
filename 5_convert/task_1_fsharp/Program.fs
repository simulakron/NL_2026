open System
open System.IO
open System.Text
open System.Collections.Generic

// Разбор CSV-файла
let parseCsv (content: string) =
    let rows = ResizeArray<string list>()
    let currentRow = ResizeArray<string>()
    let field = StringBuilder()

    let mutable inQuotes = false
    let mutable i = 0

    while i < content.Length do
        let c = content.[i]

        if c = '"' then
            if inQuotes && i + 1 < content.Length
               && content.[i + 1] = '"' then
                field.Append('"') |> ignore
                i <- i + 1
            else
                inQuotes <- not inQuotes

        elif c = ',' && not inQuotes then
            currentRow.Add(field.ToString())
            field.Clear() |> ignore

        elif (c = '\n' || c = '\r') && not inQuotes then
            currentRow.Add(field.ToString())
            field.Clear() |> ignore
            rows.Add(List.ofSeq currentRow)
            currentRow.Clear()

            if c = '\r' && i + 1 < content.Length
               && content.[i + 1] = '\n' then
                i <- i + 1
        else
            field.Append(c) |> ignore

        i <- i + 1

    if field.Length > 0 || currentRow.Count > 0 then
        currentRow.Add(field.ToString())
        rows.Add(List.ofSeq currentRow)

    List.ofSeq rows

// Формирование текстовой таблицы
let formatTable (rows: string list list) =
    if List.isEmpty rows then
        failwith "CSV-файл пуст."

    let columnCount = List.head rows |> List.length

    if rows |> List.exists (fun row -> List.length row <> columnCount) then
        failwith "Количество столбцов в строках не совпадает."

    // Вычисляем ширину каждого столбца
    let widths =
        [| for col in 0 .. columnCount - 1 ->
            rows
            |> List.map (fun row -> row.[col].Length)
            |> List.max |]

    // Выравнивание значений
    let formatRow (row: string list) =
        "| "
        + (row
           |> List.mapi (fun i value -> value.PadRight(widths.[i]))
           |> String.concat " | ")
        + " |"

    // Разделитель заголовка
    let separator =
        "|-"
        + (widths
           |> Array.map (fun width -> String.replicate width "-")
           |> String.concat "-|-")
        + "-|"

    let header = formatRow (List.head rows)

    let dataRows =
        rows
        |> List.tail
        |> List.map formatRow

    String.concat Environment.NewLine
        (header :: separator :: dataRows)

// Главная функция
[<EntryPoint>]
let main args =
    try
        Console.OutputEncoding <- Encoding.UTF8

        let inputFile =
            if args.Length > 0 then args.[0]
            else "input.csv"

        let outputFile =
            if args.Length > 1 then args.[1]
            else "output.txt"

        if not (File.Exists(inputFile)) then
            failwithf "Файл %s не найден." inputFile

        let content = File.ReadAllText(inputFile, Encoding.UTF8)

        let rows = parseCsv content

        let result = formatTable rows

        printfn "\nРезультат конвертации:\n"
        printfn "%s" result

        File.WriteAllText(
            outputFile,
            result + Environment.NewLine,
            Encoding.UTF8
        )

        printfn "\nРезультат сохранен в файл: %s" outputFile

        0

    with
    | ex ->
        printfn "Ошибка: %s" ex.Message
        1
