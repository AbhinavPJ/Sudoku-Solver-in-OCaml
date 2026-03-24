let () =
  let status = read_line () in
  if status = "s UNSATISFIABLE" then ()(*the first line of z3's output contains status*)
  else (
    let s = read_line () in
    let b = String.split_on_char ' ' s in
    (*9*9*9+starting character+ending '0' gives 731 for 9x9 sudoku*)
    let n = if List.length b <740 then 9 else 16 in (*the second line of z3's output contains the solution, the number of literals can be used to determine the size of the sudoku grid*)
    let f x = (*fortunately, the order in which the literals are printed corresponds to the order in which we would generally print them*)
      let base = n - ((n - (int_of_string x mod n)) mod n) in (*this effectively inverts the flatten operation used previously*)
      if n = 9 then string_of_int base
      else
        let better = base - 1 in (*the conventions of 16x16 is different from 9x9 sudoku*)
        if better <= 9 then string_of_int better
        else String.make 1 (Char.chr (better - 10 + Char.code 'A'))
    in
    let y = match b with x :: xs -> xs | _ -> [] in(*we delete the first element which is not part of the solution*)
    (*I want only strings in x which are non zero so we use List.filter*)
    let x = List.filter (fun s -> s <> "0") y in
    let rec printer lst acc =(*th`e main external function,which iterates through the list of literals and prints the corresponding value of the literals that are positive*)
      match lst with
      | [] -> ()
      | [ "" ] -> ()
      | x :: xs ->
          if x.[0] <> '-' then (
            print_string (f x);
            if acc mod n = n - 1 then print_newline ();
            printer xs (acc + 1))
          else printer xs acc
    in
    printer x 0)
