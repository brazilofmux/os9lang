; map-into with more elements than a small integer has: its two steps, as all of it takes minutes. A list with a point is no vector
(defglobal v (create-vector 16390 1))
(set-elt 7 v 16389)
(%put v 16385 5) (%put v 16384 4)
(print (list (elt v 0) (elt v 1) (elt v 16383) (elt v 16384) (elt v 16385) (%step (list v v) 16389) (%step (list v v) 16385) (%step (list v v) 16390)))
(print (map-into (create-vector 5 0) (lambda (x) (+ x 1)) v))
(print (block b (with-handler (lambda (c) (return-from b (class-of c))) (convert '(1 . 2) <general-vector>))))
