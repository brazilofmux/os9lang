; what is read of a stream in parts: others read on where it ends, after an error, too
(defun rest-of (s) (let ((l nil)) (let ((c (read-char s nil))) (while c (setq l (cons c l)) (setq c (read-char s nil)))) (length l)))
(defun show (s)
  (print (read s)) (print (read-char s)) (print (read s)) (print (preview-char s)) (print (read-line s)) (print (read-line s))
  (print (block b (with-handler (lambda (c) (return-from b (list 'error (read-line s)))) (read s))))
  (print (block b (with-handler (lambda (c) (return-from b 'dot)) (read s)))) (print (read-line s))
  (print (read s)) (print (read-char s)) (print (rest-of s)) (print (read s nil 'end)))
(defglobal text "(a b)x 12(c) the rest of it
second line
  #q after it
(a . b c) more
; a comment
#| and
one more |# \"string
in two lines\" tail
last")
(show (create-string-input-stream text))
(with-open-output-file (f "rd.tmp") (format f text))
(with-open-input-file (f "rd.tmp") (show f))
(defun longer (n) (let ((r "")) (for ((i 0 (+ i 1))) ((= i n) r) (setq r (string-append r (convert i <string>) " ")))))
(with-open-output-file (f "rd.tmp") (for ((n 60 (+ n 7))) ((> n 130)) (format f "(~A)~A~%" (longer n) n)) (format f "~%") (for ((i 0 (+ i 1))) ((= i 600)) (format f "~D-" i)) (format f "~%end"))
(with-open-input-file (f "rd.tmp")
  (for ((n 60 (+ n 7))) ((> n 130)) (print (list n (length (read f)) (read f) (read-char f))))
  (print (read-line f)) (let ((l (read-line f))) (print (list (length l) (subseq l 0 9) (subseq l 2280 2290)))) (print (read-line f)) (print (read-line f nil)))
(with-open-input-file (f "rd.tmp")
  (for ((n 60 (+ n 7))) ((> n 130)) (let ((l (read-line f))) (print (list (length l) (elt l (- (length l) 1)))))))
(with-open-io-file (f "rd.tmp") (print (length (read f))) (format f "!") (print (read-char f)) (print (length (read-line f))))
