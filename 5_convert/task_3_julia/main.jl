using CSV

# Экранирование специальных символов XML.
function xml_escape(value)
    value === missing && return ""
    text = string(value)
    text = replace(text, "&" => "&amp;")
    text = replace(text, "<" => "&lt;")
    text = replace(text, ">" => "&gt;")
    text = replace(text, "\"" => "&quot;")
    text = replace(text, "'" => "&apos;")
    return text
end

# Преобразование заголовка CSV в допустимое имя XML-элемента.
function xml_tag(name, used)
    tag = replace(String(name), r"[^A-Za-z0-9_.-]" => "_")

    if isempty(tag) || !occursin(r"^[A-Za-z_]", tag)
        tag = "field_" * tag
    end

    # XML-имена не должны начинаться с xml (в любом регистре).
    if startswith(lowercase(tag), "xml")
        tag = "field_" * tag
    end

    base = tag
    suffix = 2
    while tag in used
        tag = base * "_" * string(suffix)
        suffix += 1
    end

    push!(used, tag)
    return tag
end

function csv_to_xml(input_file, output_file)
    if !isfile(input_file)
        error("CSV-файл не найден: $input_file")
    end

    # normalizenames=false сохраняет исходные заголовки насколько возможно.
    data = CSV.File(input_file; normalizenames=false, stringtype=String)
    headers = propertynames(data)

    isempty(headers) && error("CSV-файл не содержит столбцов.")

    used_tags = Set{String}()
    tags = [xml_tag(header, used_tags) for header in headers]

    open(output_file, "w") do io
        println(io, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>")
        println(io, "<records>")

        for row in data
            println(io, "  <record>")

            for (header, tag) in zip(headers, tags)
                value = getproperty(row, header)
                println(io, "    <", tag, ">", xml_escape(value),
                        "</", tag, ">")
            end

            println(io, "  </record>")
        end

        println(io, "</records>")
    end

    println("Готово! XML-файл сохранён: ", abspath(output_file))
end

# Имена файлов относительно папки, из которой запущена программа.
input_file = length(ARGS) >= 1 ? ARGS[1] : "input.csv"
output_file = length(ARGS) >= 2 ? ARGS[2] : "output.xml"

try
    csv_to_xml(input_file, output_file)
catch error
    println(stderr, "Ошибка: ", sprint(showerror, error))
    exit(1)
end
