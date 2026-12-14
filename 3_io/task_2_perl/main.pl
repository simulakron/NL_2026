use strict;
use warnings;
use utf8;

binmode(STDOUT, ":encoding(UTF-8)");

# Получение имён файлов
print "Введите имя исходного файла: ";
my $input_file = <STDIN>;
chomp($input_file);

print "Введите имя выходного файла: ";
my $output_file = <STDIN>;
chomp($output_file);

# Открытие исходного файла
open(my $in, '<:encoding(UTF-8)', $input_file)
    or die "Ошибка открытия исходного файла: $!";

# Создание выходного файла
open(my $out, '>:encoding(UTF-8)', $output_file)
    or die "Ошибка создания выходного файла: $!";

# Счётчики
my $lines = 0;
my $words = 0;
my $chars = 0;

# Построчное копирование и подсчёт
while (my $line = <$in>) {

    # Подсчёт строк
    $lines++;

    # Подсчёт символов (включая пробелы и переносы строк)
    $chars += length($line);

    # Подсчёт слов
    my @found_words = $line =~
        /[\p{L}\p{N}]+(?:['’\-][\p{L}\p{N}]+)*/gu;

    $words += scalar @found_words;

    # Копирование строки в выходной файл
    print {$out} $line
        or die "Ошибка записи в выходной файл: $!";
}

# Закрытие файлов
close($in) or die "Ошибка закрытия исходного файла: $!";
close($out) or die "Ошибка закрытия выходного файла: $!";

# Вывод статистики
print "\n===== Результат обработки =====\n";
print "Количество строк: $lines\n";
print "Количество слов: $words\n";
print "Количество символов: $chars\n";
print "Файл успешно скопирован!\n";
