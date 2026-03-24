let () =
  let s = read_line() in
  let verdict = if (String.contains s 'U' || String.contains s 'u')  then "UNIQUE" else "MULTIPLE SOLUTIONS" in
  print_string verdict (*prints the final verdict*)
;;