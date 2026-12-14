(defn knapsack [items capacity]
  ;; Базовый случай рекурсии
  (if (empty? items)
    {:value 0
     :weight 0
     :items []}

    (let [item (first items)
          remaining-items (rest items)

          ;; Вариант 1: не брать предмет
          without-item (knapsack remaining-items capacity)]

      ;; Проверяем, помещается ли предмет
      (if (> (:weight item) capacity)
        without-item

        ;; Вариант 2: взять предмет
        (let [result (knapsack remaining-items
                               (- capacity (:weight item)))

              with-item
              {:value (+ (:value item) (:value result))
               :weight (+ (:weight item) (:weight result))
               :items (cons item (:items result))}]

          ;; Выбираем лучший вариант
          (if (> (:value with-item)
                 (:value without-item))
            with-item
            without-item))))))

;; ============================================
;; ГЛАВНАЯ ФУНКЦИЯ
;; ============================================

(defn -main []
  (let [capacity 10

        items [{:name "Книга" :weight 2 :value 3}
               {:name "Ноутбук" :weight 3 :value 4}
               {:name "Наушники" :weight 4 :value 5}
               {:name "Монитор" :weight 5 :value 8}
               {:name "Принтер" :weight 9 :value 10}]

        result (knapsack items capacity)]

    (println "====================================")
    (println "         ЗАДАЧА О РЮКЗАКЕ")
    (println "====================================")

    (println "\nВместимость рюкзака:" capacity)

    (println "\nДоступные предметы:")

    (doseq [item items]
      (println (str "- " (:name item)
                    " | Вес: " (:weight item)
                    " | Стоимость: " (:value item))))

    (println "\nВыбранные предметы:")

    (doseq [item (:items result)]
      (println (str "- " (:name item)
                    " | Вес: " (:weight item)
                    " | Стоимость: " (:value item))))

    (println "\n====================================")
    (println "РЕЗУЛЬТАТ")
    (println "====================================")

    (println "Максимальная стоимость:" (:value result))
    (println "Суммарный вес:" (:weight result))
    (println "Вместимость рюкзака:" capacity)

    (println "====================================")))

;; Запуск программы
(-main)
