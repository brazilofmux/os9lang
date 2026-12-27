; islisp hello.lsp
(format (standard-output) "Hello!~%")
(for ((i 1 (* i 2))) ((= i 256))
  (format (standard-output) "~D in binary is ~B~%" i i))
(format (standard-output) "2 to the 200th is ~D~%" (expt 2 200))
