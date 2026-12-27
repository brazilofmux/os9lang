; all ways to put n queens on a board of n x n, none in reach of another: islisp queens.lsp
(defun safe (q others)
  (let ((d 0))
    (block nil
      (mapc (lambda (o)
              (setq d (+ d 1))
              (if (or (= o q) (= (abs (- o q)) d)) (return-from nil nil)))
            others)
      t)))

(defun queens (n placed found)
  (if (= (length placed) n)
      (funcall found placed)
    (for ((q 1 (+ q 1))) ((> q n))
      (if (safe q placed) (queens n (cons q placed) found)))))

(let ((count 0))
  (queens 6 nil (lambda (b) (setq count (+ count 1)) (format (standard-output) "~A~%" b)))
  (format (standard-output) "~D ways for 6 queens~%" count))
