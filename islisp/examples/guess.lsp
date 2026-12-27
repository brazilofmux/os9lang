; A program of its own: "islisp guess.lsp" makes the image guess.img, and "islisp -i guess.img" plays
(defun ask (text)
  (format (standard-output) "~A" text) (finish-output (standard-output))
  (read (standard-input) nil nil))

(defun guess ()
  (let ((secret (+ 1 (mod (get-universal-time) 100))) (tries 0) (answer 0))
    (format (standard-output) "I think of a number from 1 to 100.~%")
    (while (not (eql answer secret))
      (setq answer (ask "Your guess? ")) (setq tries (+ tries 1))
      (cond ((null answer) (setq answer secret))
            ((not (integerp answer)) (format (standard-output) "That is no number.~%"))
            ((< answer secret) (format (standard-output) "It is larger.~%"))
            ((> answer secret) (format (standard-output) "It is smaller.~%"))
            (t (format (standard-output) "Yes, after ~D.~%" tries))))))

(save-image "guess.img" #'guess)
(format (standard-output) "Now: islisp -i guess.img~%")
