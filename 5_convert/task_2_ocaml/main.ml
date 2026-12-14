type value =
  | String of string
  | Number of string

type json_object = (string * value) list

exception Parse_error of string

(* ---------- Парсер входных данных ---------- *)

let parse input =
  let pos = ref 0 in
  let len = String.length input in

  let peek () =
    if !pos < len then input.[!pos] else '\000'
  in

  let skip_spaces () =
    while !pos < len &&
      List.mem (peek ()) [' '; '\n'; '\r'; '\t']
    do
      incr pos
    done
  in

  let expect c =
    if peek () = c then incr pos
    else raise (Parse_error
      (Printf.sprintf "Ожидался символ '%c', позиция %d" c !pos))
  in

  let hex_value c =
    match c with
    | '0'..'9' -> Char.code c - Char.code '0'
    | 'a'..'f' -> Char.code c - Char.code 'a' + 10
    | 'A'..'F' -> Char.code c - Char.code 'A' + 10
    | _ -> raise (Parse_error "Некорректная Unicode-последовательность")
  in

  let parse_hex4 () =
    let result = ref 0 in
    for _ = 1 to 4 do
      if !pos >= len then
        raise (Parse_error "Незавершённая Unicode-последовательность");
      result := !result * 16 + hex_value (peek ());
      incr pos
    done;
    !result
  in

  let add_utf8 buffer code =
    if code <= 0x7F then
      Buffer.add_char buffer (Char.chr code)
    else if code <= 0x7FF then (
      Buffer.add_char buffer (Char.chr (0xC0 lor (code lsr 6)));
      Buffer.add_char buffer (Char.chr (0x80 lor (code land 0x3F)))
    )
    else if code <= 0xFFFF then (
      Buffer.add_char buffer (Char.chr (0xE0 lor (code lsr 12)));
      Buffer.add_char buffer (Char.chr (0x80 lor ((code lsr 6) land 0x3F)));
      Buffer.add_char buffer (Char.chr (0x80 lor (code land 0x3F)))
    )
    else (
      Buffer.add_char buffer (Char.chr (0xF0 lor (code lsr 18)));
      Buffer.add_char buffer (Char.chr (0x80 lor ((code lsr 12) land 0x3F)));
      Buffer.add_char buffer (Char.chr (0x80 lor ((code lsr 6) land 0x3F)));
      Buffer.add_char buffer (Char.chr (0x80 lor (code land 0x3F)))
    )
  in

  (* Чтение строки с обработкой escape-последовательностей *)
  let parse_string () =
    expect '"';
    let buffer = Buffer.create 32 in

    let rec read () =
      if !pos >= len then
        raise (Parse_error "Незакрытая строка");

      let c = peek () in
      incr pos;

      match c with
      | '"' -> Buffer.contents buffer
      | '\\' ->
          if !pos >= len then
            raise (Parse_error "Незавершённая escape-последовательность");

          let escaped = peek () in
          incr pos;

          (match escaped with
          | '"' -> Buffer.add_char buffer '"'
          | '\\' -> Buffer.add_char buffer '\\'
          | '/' -> Buffer.add_char buffer '/'
          | 'b' -> Buffer.add_char buffer '\b'
          | 'f' -> Buffer.add_char buffer '\012'
          | 'n' -> Buffer.add_char buffer '\n'
          | 'r' -> Buffer.add_char buffer '\r'
          | 't' -> Buffer.add_char buffer '\t'
          | 'u' ->
              let code = parse_hex4 () in
              let code =
                if code >= 0xD800 && code <= 0xDBFF then (
                  if !pos + 2 > len ||
                     input.[!pos] <> '\\' ||
                     input.[!pos + 1] <> 'u'
                  then raise (Parse_error "Некорректная суррогатная пара");

                  pos := !pos + 2;
                  let low = parse_hex4 () in

                  if low < 0xDC00 || low > 0xDFFF then
                    raise (Parse_error "Некорректная суррогатная пара");

                  0x10000 + ((code - 0xD800) lsl 10)
                    + (low - 0xDC00)
                )
                else if code >= 0xDC00 && code <= 0xDFFF then
                  raise (Parse_error "Некорректный Unicode-символ")
                else code
              in
              add_utf8 buffer code
          | _ -> raise (Parse_error "Неизвестная escape-последовательность"));
          read ()
      | c when Char.code c < 0x20 ->
          raise (Parse_error "Недопустимый управляющий символ в строке")
      | c ->
          Buffer.add_char buffer c;
          read ()
    in
    read ()
  in

  (* Чтение чисел по правилам JSON *)
  let parse_number () =
    let start = !pos in

    let is_digit c = c >= '0' && c <= '9' in

    if peek () = '-' then incr pos;

    (match peek () with
    | '0' -> incr pos
    | '1'..'9' ->
        incr pos;
        while is_digit (peek ()) do incr pos done
    | _ -> raise (Parse_error "Некорректное число"));

    if peek () = '.' then (
      incr pos;
      if not (is_digit (peek ())) then
        raise (Parse_error "После точки ожидались цифры");
      while is_digit (peek ()) do incr pos done
    );

    if peek () = 'e' || peek () = 'E' then (
      incr pos;
      if peek () = '+' || peek () = '-' then incr pos;
      if not (is_digit (peek ())) then
        raise (Parse_error "Некорректная экспонента");
      while is_digit (peek ()) do incr pos done
    );

    Number (String.sub input start (!pos - start))
  in

  let parse_value () =
    skip_spaces ();
    match peek () with
    | '"' -> String (parse_string ())
    | '-' | '0'..'9' -> parse_number ()
    | _ -> raise (Parse_error
        (Printf.sprintf "Неизвестное значение, позиция %d" !pos))
  in

  (* Разбор одного объекта *)
  let parse_object () =
    expect '{';
    skip_spaces ();

    let rec fields acc =
      skip_spaces ();

      if peek () = '}' then (
        incr pos;
        List.rev acc
      )
      else (
        let key = parse_string () in
        skip_spaces ();
        expect ':';
        let value = parse_value () in
        skip_spaces ();

        let next = peek () in

        if next = ',' then (
          incr pos;
          fields ((key, value) :: acc)
        )
        else if next = '}' then (
          incr pos;
          List.rev ((key, value) :: acc)
        )
        else
          raise (Parse_error "Ожидалась запятая или закрывающая скобка")
      )
    in
    fields []
  in

  (* Разбор массива объектов *)
  let parse_array () =
    expect '[';
    skip_spaces ();

    let rec objects acc =
      skip_spaces ();

      if peek () = ']' then (
        incr pos;
        List.rev acc
      )
      else (
        let obj = parse_object () in
        skip_spaces ();

        if peek () = ',' then (
          incr pos;
          objects (obj :: acc)
        )
        else if peek () = ']' then (
          incr pos;
          List.rev (obj :: acc)
        )
        else
          raise (Parse_error "Ожидалась запятая или закрывающая скобка")
      )
    in
    objects []
  in

  skip_spaces ();
  let result = parse_array () in
  skip_spaces ();

  if !pos <> len then
    raise (Parse_error "Лишние данные после массива");

  result


(* ---------- Экранирование XML ---------- *)

let escape_xml text =
  let buffer = Buffer.create (String.length text) in

  String.iter (fun c ->
    match c with
    | '&' -> Buffer.add_string buffer "&amp;"
    | '<' -> Buffer.add_string buffer "&lt;"
    | '>' -> Buffer.add_string buffer "&gt;"
    | '"' -> Buffer.add_string buffer "&quot;"
    | '\'' -> Buffer.add_string buffer "&apos;"
    | _ -> Buffer.add_char buffer c
  ) text;

  Buffer.contents buffer


(* ---------- Формирование XML ---------- *)

(* Преобразование названий полей в допустимые имена XML-элементов *)
let xml_name name =
  let valid_start c =
    (c >= 'a' && c <= 'z') ||
    (c >= 'A' && c <= 'Z') ||
    c = '_' || c = ':'
  in

  let valid_char c =
    valid_start c ||
    (c >= '0' && c <= '9') ||
    c = '-' || c = '.'
  in

  let buffer = Buffer.create (String.length name) in

  String.iteri (fun i c ->
    if (i = 0 && valid_start c) ||
       (i > 0 && valid_char c)
    then Buffer.add_char buffer c
    else Buffer.add_char buffer '_'
  ) name;

  if name = "" then "field" else Buffer.contents buffer


let object_to_xml obj =
  let buffer = Buffer.create 128 in

  Buffer.add_string buffer "  <record>\n";

  List.iter (fun (key, value) ->
    let tag = xml_name key in

    let content =
      match value with
      | String s -> s
      | Number n -> n
    in

    Buffer.add_string buffer "    <";
    Buffer.add_string buffer tag;
    Buffer.add_string buffer ">";
    Buffer.add_string buffer (escape_xml content);
    Buffer.add_string buffer "</";
    Buffer.add_string buffer tag;
    Buffer.add_string buffer ">\n"
  ) obj;

  Buffer.add_string buffer "  </record>\n";
  Buffer.contents buffer


let convert_to_xml objects =
  let buffer = Buffer.create 512 in

  Buffer.add_string buffer
    "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n";
  Buffer.add_string buffer "<records>\n";

  List.iter (fun obj ->
    Buffer.add_string buffer (object_to_xml obj)
  ) objects;

  Buffer.add_string buffer "</records>\n";

  Buffer.contents buffer


(* ---------- Главная функция программы ---------- *)

let () =
  let input_file =
    if Array.length Sys.argv > 1 then Sys.argv.(1)
    else "input.json"
  in

  let output_file =
    if Array.length Sys.argv > 2 then Sys.argv.(2)
    else "output.xml"
  in

  try
    (* Чтение входного файла *)
    let channel = open_in_bin input_file in
    let length = in_channel_length channel in
    let input = really_input_string channel length in
    close_in channel;

    (* Разбор входных данных *)
    let objects = parse input in

    (* Преобразование в XML *)
    let xml = convert_to_xml objects in

    (* Запись результата *)
    let output = open_out_bin output_file in
    output_string output xml;
    close_out output;

    Printf.printf "Преобразование успешно выполнено!\n";
    Printf.printf "Количество объектов: %d\n" (List.length objects);
    Printf.printf "Результат сохранён в файле: %s\n" output_file

  with
  | Parse_error message ->
      Printf.eprintf "Ошибка разбора данных: %s\n" message;
      exit 1
  | Sys_error message ->
      Printf.eprintf "Ошибка работы с файлом: %s\n" message;
      exit 1
  | e ->
      Printf.eprintf "Неожиданная ошибка: %s\n" (Printexc.to_string e);
      exit 1
