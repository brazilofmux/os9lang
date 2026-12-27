; counts the words of a file, here of the readme: islisp words.lsp
(defun letterp (c) (or (and (char<= #\a c) (char<= c #\z)) (and (char<= #\A c) (char<= c #\Z))))

(defun count-words (name)
  (let ((words 0) (lines 0) (inside nil))
    (with-open-input-file (in name)
      (let ((line (read-line in nil nil)))
        (while line
          (setq lines (+ lines 1)) (setq inside nil)
          (for ((i 0 (+ i 1)) (n (length line))) ((= i n))
            (cond ((not (letterp (elt line i))) (setq inside nil))
                  ((not inside) (setq inside t) (setq words (+ words 1)))))
          (setq line (read-line in nil nil)))))
    (format (standard-output) "~A: ~D lines, ~D words~%" name lines words)))

(count-words "readme")
