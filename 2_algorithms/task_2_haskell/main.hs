-- Проверка, является ли строка палиндромом
isPalindrome :: String -> Bool
isPalindrome s = s == reverse s

-- Получение всех возможных разбиений строки
palindromePartitions :: String -> [[String]]
palindromePartitions [] = [[]]
palindromePartitions s =
    [ prefix : rest
    | i <- [1 .. length s]
    , let (prefix, suffix) = splitAt i s
    , isPalindrome prefix
    , rest <- palindromePartitions suffix
    ]

-- Вывод результатов
main :: IO ()
main = do
    putStrLn "Enter a string:"
    input <- getLine

    let results = palindromePartitions input

    putStrLn "\nPalindrome partitions:"

    if null results
        then putStrLn "No partitions found."
        else mapM_ (putStrLn . unwords . intersperse "|") results

    putStrLn ("\nNumber of partitions: " ++ show (length results))

-- Вспомогательная функция для разделения элементов
intersperse :: a -> [a] -> [a]
intersperse _ [] = []
intersperse _ [x] = [x]
intersperse separator (x:xs) = x : separator : intersperse separator xs
