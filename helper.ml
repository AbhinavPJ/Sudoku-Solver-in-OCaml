
let read_lines () =(*this function reads all lines in the input source,the function is robust enough to filter out empty lines*)
  let rec reading acc = 
    try
      let line = read_line () in
      if line = "" then reading acc
      else
      reading (line :: acc)
    with End_of_file ->  acc
  in
 reading []
let flatten n r c v = (n * n * (r - 1)) + (n * (c - 1)) + v (*same as in sudoku2cnf.ml*)

let () =
  let x = read_lines () in (*x stores the sudoku grid*)
  let n = List.length x in (*n is 9 for 9x9 and 16 for 16x16 sudoku*)
  let val_of_ch ch =(*same as in sudoku2cnf,ml*)
    let raw_val =
      if ch >= '0' && ch <= '9' then Char.code ch - Char.code '0'
      else if ch>='a' then 10 + Char.code ch - Char.code 'a'
      else 10 + Char.code ch - Char.code 'A'
    in
    if n = 16 then raw_val + 1 else raw_val
  in
  (*the below function creates n*n literals, the or of the negation of these represents the clause to be added
    similar to specific_clues function in sudoku2cnf.ml,we do not perform O(n) lookup for each cell, rather we smartly 
    keep track of the active row and the remaining rows to be processed*)
  let specific_clues grid =
    let rec calc r c grid_state row =
      if r = 0 then ()
      else if c = 0 then
        let next_state = match grid_state with x :: xs -> xs | [] -> [] in
        calc (r - 1) n next_state ""
      else if c = n then (
        let next_row = match grid_state with x :: xs -> x | [] -> "" in
        let ch = next_row.[c - 1] in
        print_int (-flatten n r c (val_of_ch ch));
        print_string " ";
        calc r (c-1) grid_state next_row
        )
      else 
        let ch = row.[c - 1] in
        print_int (-flatten n r c (val_of_ch ch));
        print_string " ";
        calc r (c - 1) grid_state row
    in
    calc n n grid ""
  in
  specific_clues x;
  print_string "0";
  print_newline ()
