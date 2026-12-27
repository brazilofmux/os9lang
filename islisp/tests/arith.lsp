(print (list (div 7 2) (div -7 2) (div 7 -2) (div -7 -2) (mod 7 2) (mod -7 2) (mod 7 -2) (mod -7 -2) (div 6 3) (mod 6 -3) (div 0 5) (mod -16384 16383) (div -16384 16383) (div 16383 -16384) (mod 5 -16384) (div 16383 1) (mod 16383 -1)))
(print (list (* 127 129) (* -128 128) (* -1 -16383) (* 5 -7) (* 0 -9) (- -16384 -16384) (+ -16384 16383) (- 0 16383) (* 181 90)))
(defun dm (a b) (while (< a 100) (let ((q (div a b)) (r (mod a b))) (if (not (= a (+ (* q b) r))) (print (list a b q r)))) (setq a (+ a 7))))
(dm -100 3) (dm -100 -3) (dm -16000 77) (dm -16384 -5000)
