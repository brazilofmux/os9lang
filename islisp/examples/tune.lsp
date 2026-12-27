; Beethoven's Ode to Joy, and a siren: islisp tune.lsp
(mapc #'play '("T132 O3 L4 MN E E F G  G F E D  C C D E  E. D8 D2"
               "E E F G  G F E D  C C D E  D. C8 C2"))
(for ((h 400 (+ h 40))) ((= h 1200)) (sound h 20))
(for ((h 1200 (- h 40))) ((= h 400)) (sound h 20))
