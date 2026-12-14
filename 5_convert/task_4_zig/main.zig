const std = @import("std");

const Allocator = std.mem.Allocator;

// Добавление текста в выходной буфер.
fn appendText(
    list: *std.ArrayList(u8),
    allocator: Allocator,
    value: []const u8,
) !void {
    try list.appendSlice(allocator, value);
}

// Запись строки в кавычках с экранированием символов.
fn appendQuoted(
    list: *std.ArrayList(u8),
    allocator: Allocator,
    value: []const u8,
) !void {
    try list.append(allocator, '"');

    for (value) |char| {
        switch (char) {
            '"' => try appendText(list, allocator, "\\\""),
            '\\' => try appendText(list, allocator, "\\\\"),
            '\n' => try appendText(list, allocator, "\\n"),
            '\r' => try appendText(list, allocator, "\\r"),
            '\t' => try appendText(list, allocator, "\\t"),
            else => try list.append(allocator, char),
        }
    }

    try list.append(allocator, '"');
}

// Главная функция программы
pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const allocator = init.gpa;
    const cwd = std.Io.Dir.cwd();

    // Чтение входного файла.
    const input = try cwd.readFileAlloc(
        io,
        "input.ini",
        allocator,
        .limited(1024 * 1024),
    );
    defer allocator.free(input);

    // Создание выходного буфера.
    var output: std.ArrayList(u8) = .empty;
    defer output.deinit(allocator);

    var lines = std.mem.splitScalar(u8, input, '\n');

    var line_number: usize = 0;
    var section_found = false;

    while (lines.next()) |original_line| {
        line_number += 1;

        const line = std.mem.trim(
            u8,
            original_line,
            " \t\r",
        );

        // Пропуск пустых строк.
        if (line.len == 0) {
            continue;
        }

        // Игнорирование комментариев.
        if (line[0] == ';' or line[0] == '#') {
            continue;
        }

        // Обработка секций.
        if (line[0] == '[') {
            if (line.len < 3 or line[line.len - 1] != ']') {
                std.debug.print(
                    "Ошибка в строке {d}: неправильная секция\n",
                    .{line_number},
                );
                return error.InvalidSection;
            }

            const section_name = std.mem.trim(
                u8,
                line[1 .. line.len - 1],
                " \t",
            );

            if (section_name.len == 0) {
                std.debug.print(
                    "Ошибка в строке {d}: пустая секция\n",
                    .{line_number},
                );
                return error.InvalidSection;
            }

            if (section_found) {
                try appendText(&output, allocator, "\n");
            }

            try appendText(&output, allocator, "[");
            try appendText(&output, allocator, section_name);
            try appendText(&output, allocator, "]\n");

            section_found = true;
            continue;
        }

        // Поиск символа '='.
        const separator = std.mem.findScalar(
            u8,
            line,
            '=',
        ) orelse {
            std.debug.print(
                "Ошибка в строке {d}: отсутствует '='\n",
                .{line_number},
            );
            return error.InvalidKeyValue;
        };

        // Получение ключа и значения.
        const key = std.mem.trim(
            u8,
            line[0..separator],
            " \t",
        );

        const value = std.mem.trim(
            u8,
            line[separator + 1 ..],
            " \t",
        );

        if (key.len == 0) {
            std.debug.print(
                "Ошибка в строке {d}: пустой ключ\n",
                .{line_number},
            );
            return error.InvalidKeyValue;
        }

        // Запись пары в TOML.
        try appendText(&output, allocator, key);
        try appendText(&output, allocator, " = ");
        try appendQuoted(&output, allocator, value);
        try appendText(&output, allocator, "\n");
    }

    // Сохранение результата.
    try cwd.writeFile(io, .{
        .sub_path = "output.toml",
        .data = output.items,
    });

    std.debug.print(
        "Конвертация успешно завершена!\n",
        .{},
    );

    std.debug.print(
        "Результат сохранен в output.toml\n",
        .{},
    );
}
