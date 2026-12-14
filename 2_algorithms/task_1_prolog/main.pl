% Факты: узлы дерева и их значения
node(n1, 10).
node(n2, 5).
node(n3, 20).
node(n4, 3).
node(n5, 7).
node(n6, 15).
node(n7, 25).

% Связи между узлами дерева
edge(n1, n2).
edge(n1, n3).
edge(n2, n4).
edge(n2, n5).
edge(n3, n6).
edge(n3, n7).

% Корневой узел дерева
root(n1).

% Рекурсивный поиск элемента.
% Базовый случай: элемент найден в текущем узле.
find_path(Node, Target, [Value]) :-
    node(Node, Value),
    Value = Target.

% Рекурсивный случай: переход к дочернему узлу.
find_path(Node, Target, [Value | Path]) :-
    node(Node, Value),
    edge(Node, Child),
    find_path(Child, Target, Path).

% Предикат поиска элемента и вывода пути.
search(Target) :-
    root(Root),
    (
        find_path(Root, Target, Path)
        ->
        format('Element ~w found in the tree.~n', [Target]),
        format('Path from root: ~w~n', [Path])
        ;
        format('Element ~w not found in the tree.~n', [Target])
    ).
