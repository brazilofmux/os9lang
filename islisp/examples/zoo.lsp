; classes, generic functions and conditions: islisp zoo.lsp
(defclass <animal> () ((name :initarg name :reader name-of) (weight :initarg weight :accessor weight-of)))
(defclass <bird> (<animal>) ((flies :initform t :initarg flies :reader flies-p)))
(defclass <fish> (<animal>) ())

(defgeneric describe (a))
(defmethod describe ((a <animal>)) (format (standard-output) "~A, ~D kg" (name-of a) (weight-of a)))
(defmethod describe ((a <bird>)) (call-next-method) (format (standard-output) (if (flies-p a) ", flies" ", walks")))
(defmethod describe :after ((a <animal>)) (format (standard-output) ".~%"))

(defgeneric feed (a food))
(defmethod feed ((a <animal>) (food <integer>)) (setf (weight-of a) (+ (weight-of a) food)))
(defmethod feed ((a <animal>) (food <null>)) (error "~A is hungry" (name-of a)))

(defglobal zoo (list (create (class <bird>) 'name "Ostrich" 'weight 120 'flies nil)
                     (create (class <bird>) 'name "Goose" 'weight 5)
                     (create (class <fish>) 'name "Carp" 'weight 9)))
(mapc #'describe zoo)
(mapc (lambda (a food)
        (block meal
          (with-handler (lambda (c)
                          (report-condition c (standard-output)) (format (standard-output) "!~%")
                          (return-from meal nil))
            (feed a food))))
      zoo '(4 1 nil))
(mapc #'describe zoo)
