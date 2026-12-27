; a night sky, and a ball that bounces: any key ends it. islisp draw.lsp
(defglobal seed 7)
(defun chance (n) (setq seed (mod (+ (* seed 3125) 6923) 32768)) (mod (div seed 4) n))

(defun sky ()
  (for ((k 0 (+ k 1))) ((= k 60)) (gdot (chance 320) (chance 120) (if (= (chance 2) 0) 7 15)))
  (gdisk 260 35 18 15 14)
  (for ((x 0 (+ x 20))) ((>= x 320))
    (let ((h (+ 20 (chance 60))))
      (gfill x (- 170 h) (+ x 17) 170 1)
      (for ((y (- 175 h) (+ y 8))) ((>= y 165))
        (if (< (chance 3) 2) (gfill (+ x 3) y (+ x 6) (+ y 3) 14))
        (if (< (chance 3) 2) (gfill (+ x 10) y (+ x 13) (+ y 3) 14)))))
  (gfill 0 171 319 199 2))

(defun play-ball ()
  (gdisk 10 8 10 8 12) (gdisk 7 5 3 2 15)       ; drawn once; then it is a piece of the picture
  (let ((ball (gget 0 0 21 17)) (x 40) (y 40) (dx 5) (dy 0) (under nil))
    (gclear 0) (sky)
    (while (null (gkey))
      (setq under (gget x y 21 17))
      (gput x y ball 4)
      (gwait 2)
      (gput x y under)
      (setq dy (+ dy 1)) (setq x (+ x dx)) (setq y (+ y dy))
      (if (or (< x 5) (> x 290)) (setq dx (- dx)))
      (if (> y 154) (progn (setq y 154) (setq dy (- 1 dy)))))))

(if (gopen 320 16) (play-ball) (format (standard-output) "There is no window left~%"))
