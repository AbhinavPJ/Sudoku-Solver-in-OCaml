(*read_grid function reads the input source line by line until an EOF error is thrown and returns the list of lines.
The code is also robust enough to filter out empty lines*)
let read_grid () =
  let rec reading acc =
    try
      let line = read_line () 
    in
      if line="" then reading acc
      else
      reading (line :: acc)
    with End_of_file -> acc
  in
  reading []

let grid =
  read_grid () (*grid is a list of strings representing the sudoku grid*)

let n = List.length grid (*n is the size of the grid, either 9 or 16*)
let num_vars = n * n * n
(*each boolean in our system is f(i,j,v) so the total number of variables is n^3*)
let subgrid =
  if n = 16 then 4
  else 3 (*size of each subgrid, 3 for 9x9 sudoku and 4 for 16x16 sudoku*)
(*we encode f(i,j,v) as x_k, k=(r-1)*n*n + (c-1)*n + v since Z3 accepts variables numbered from 1 to num_vars*)
let flatten r c v = (n * n * (r - 1)) + (n * (c - 1)) + v
let essential grid =
  (*each cell in a sudoku grid has at least one value,so we perform a tail recursion to visit each cell and generate
  the clause f(r,c,1)V f(r,c,2) V ... V f(r,c,n) *)
  let rec atleast r c v acc acc_temp =
    if r = 0 then acc
    else if c = 0 then atleast (r - 1) n v acc []
    else if v = 0 then atleast r (c - 1) n (acc_temp :: acc) []
    else atleast r c (v - 1) acc (flatten r c v :: acc_temp)
  (*each cell in a sudoku grid has at most one value, so we perform a tail recursion to visit each cell and generate
  the clause !f(r,c,v1) V !f(r,c,v2) for all pairs (v1,v2) with v1 < v2 *)
  and atmost r c v1 v2 acc =
    if r = 0 then acc
    else if c = 0 then atmost (r - 1) n n (n - 1) acc
    else if v1 = 1 then atmost r (c - 1) n (n - 1) acc
    else if v2 = 1 then atmost r c (v1 - 1) (v1 - 2) acc
    else [ -flatten r c v1; -flatten r c v2 ] :: atmost r c v1 (v2 - 1) acc
  in
  atleast n n n [] [] @ atmost n n n (n - 1) []

let row_clauses grid =
  (*each row in a sudoku grid has at least one of each value, so we perform a tail recursion to visit each combination of (row,value) and generate
    the clause f(r,1,v) V f(r,2,v) V ... V f(r,n,v) *)
  let rec atleast r c v acc_fin acc_temp =
    if r = 0 then acc_fin
    else if v = 0 then atleast (r - 1) n n acc_fin acc_temp
    else if c = 0 then atleast r n (v - 1) (acc_temp :: acc_fin) []
    else atleast r (c - 1) v acc_fin (flatten r c v :: acc_temp)
  and
      (*each row in a sudoku grid has at most one of each value, so we perform a tail recursion to visit each combination of (row,value) and generate
    the clause !f(r,c1,v) V !f(r,c2,v) for all pairs (c1,c2) with c1 < c2 *)
      atmost r c1 c2 v acc =
    if r = 0 then acc
    else if v = 0 then atmost (r - 1) n (n - 1) n acc
    else if c1 = 1 then atmost r n (n - 1) (v - 1) acc
    else if c2 = 0 then atmost r (c1 - 1) (c1 - 2) v acc
    else atmost r c1 (c2 - 1) v ([ -flatten r c1 v; -flatten r c2 v ] :: acc)
  in
  atleast n n n [] [] @ atmost n n (n - 1) n []

let col_clauses grid =
  (*each column in a sudoku grid has at least one of each value, so we perform a tail recursion to visit each combination of (col,value) and generate
    the clause f(1,c,v) V f(2,c,v) V ... V f(n,c,v) *)
  let rec atleast r c v acc_fin acc_temp =
    if c = 0 then acc_fin
    else if v = 0 then atleast n (c - 1) n acc_fin acc_temp
    else if r = 0 then atleast n c (v - 1) (acc_temp :: acc_fin) []
    else atleast (r - 1) c v acc_fin (flatten r c v :: acc_temp)
  and
      (*each column in a sudoku grid has at most one of each value, so we perform a tail recursion to visit each combination of (col,value) and generate
    the clause !f(r1,c,v) V !f(r2,c,v) for all pairs (r1,r2) with r1 < r2 *)
      atmost r1 r2 c v acc =
    if c = 0 then acc
    else if v = 0 then atmost n (n - 1) (c - 1) n acc
    else if r1 = 1 then atmost n (n - 1) c (v - 1) acc
    else if r2 = 0 then atmost (r1 - 1) (r1 - 2) c v acc
    else atmost r1 (r2 - 1) c v ([ -flatten r1 c v; -flatten r2 c v ] :: acc)
  in
  atleast n n n [] [] @ atmost n n (n - 1) n []

let subgrid_clauses grid =
  (*We divide our complete recursion into 2 parts:
  1. at least: we perform a tail recursion to visit each combination  of (subgrid_row_start, subgrid_col_start, value) and 
    then call the at least_helper
  2. at least_helper: for given (subgrid_row_start, subgrid_col_start, value), we perform a tail recursion and for each value, 
    we generate the clause f(r1,c1,v) V f(r2,c2,v) V ... V f(rn,cn,v) where (ri,ci) are the cells in the subgrid
  *)
  let rec atleast_helper rn cn dr dc v acc =
    if dr = 0 then acc
    else if dc = 0 then atleast_helper rn cn (dr - 1) subgrid v acc
    else
      atleast_helper rn cn dr (dc - 1) v
        (flatten ((subgrid * (rn - 1)) + dr) ((subgrid * (cn - 1)) + dc) v
        :: acc)
  in
  let rec atleast rn cn v acc_fin =
    if rn = 0 then acc_fin
    else if cn = 0 then atleast (rn - 1) subgrid n acc_fin
    else if v = 0 then atleast rn (cn - 1) n acc_fin
    else
      let x = atleast_helper rn cn subgrid subgrid v [] in
      atleast rn cn (v - 1) (x :: acc_fin)
  in
  (*This was the trickiest part to implement. so we divide our complete recursion into 2 parts:
  1. atmost: we perform a tail recursion to visit each combination  of (subgrid_row_start, subgrid_col_start, value) and 
    then call the atmost_helper
  2. atmost_helper: For each value, we intend to create all combinations of unordered pairs of cells within the subgrid.
    to simplify this, we define a sort of "total ordering",
    what I mean by this is: each cell within subgrid has a unique (delta row, delta col) pair where delta row and delta col are the offsets of the cell wrt the starting cell of the subgrid.
    we can flatten this (delta row, delta col) pair to a single index from 0 to n-1 using the formula: index = (delta row)*subgrid + (delta col)
    now, we can simply generate all unordered pairs of indices (i,j) with i<j from 0 to n-1 using tail recursion.
    for each such pair (i,j), we can compute the actual cell coordinates (r1,c1) and (r2,c2) using the formulas:
    r1 = (subgrid*(rn-1)) + (i/subgrid) + 1
    c1 = (subgrid*(cn-1)) + (i%subgrid) + 1
    r2 = (subgrid*(rn-1)) + (j/subgrid) + 1
    c2 = (subgrid*(cn-1)) + (j%subgrid) + 1
    and then generate the clause !f(r1,c1,v) V !f(r2,c2,v)*)
  let rec atmost_helper rn cn i j v acc =
    if i = 0 then acc
    else if j = 0 then atmost_helper rn cn (i - 1) (i - 2) v acc
    else
      let r1 = (subgrid * (rn - 1)) + ((i - 1) / subgrid) + 1
      and c1 = (subgrid * (cn - 1)) + ((i - 1) mod subgrid) + 1
      and r2 = (subgrid * (rn - 1)) + ((j - 1) / subgrid) + 1
      and c2 = (subgrid * (cn - 1)) + ((j - 1) mod subgrid) + 1 in
      let x = [ -flatten r1 c1 v; -flatten r2 c2 v ] in
      atmost_helper rn cn i (j - 1) v (x :: acc)
  in
  let rec atmost rn cn v acc_fin =
    if rn = 0 then acc_fin
    else if cn = 0 then atmost (rn - 1) subgrid n acc_fin
    else if v = 0 then atmost rn (cn - 1) n acc_fin
    else
      let x = atmost_helper rn cn n (n - 1) v [] in
      atmost rn cn (v - 1) (x @ acc_fin)
  in
  atleast subgrid subgrid n [] @ atmost subgrid subgrid n []

(*the below function helps to convert the character representation of a cell's value to its corresponding integer value
  we use the below conditionals due to the peculiar representation of values in 16x16 sudoku where values 10-15 are represented as A-F *)
let val_of_ch ch =
  let raw_val =
    if ch >= '0' && ch <= '9' then Char.code ch - Char.code '0'
    else if ch>='a' then 10 + Char.code ch - Char.code 'a'
    else 10 + Char.code ch - Char.code 'A'
  in
  if n = 16 then raw_val + 1 else raw_val

(* the below function helps to add clauses to represent the existing set-values of the grid,
  it is important to note that the below version is efficient, as in it avoids O(n) lookups which would've been the case if we
    accessed using grid[r][c] directly in the nested loops.
  To avoid this,we maintain only the active row string and the remaining grid state as a list of strings,and 
  update the active row and grid state as we move along the grid in a tail recursive manner.
  it is very interesting to note that this function operates on the reversed list order as read by read_grid function and not the 
  actual grid order (from top to bottom). This is because read_grid accumulates lines in reverse order.
  However, since we are encoding the clauses based on the row and column indices, this reversal is countered by
  another reversal which happens when r=n encodes the first row of the grid, r=n-1 encodes the second row and so on.
  so ultimately, we end up encoding the cells in the correct order. (what I mean is, we encode top left cells of original input with lower indices than bottom right cells)
*)
let specific_clues grid =
  let rec calc r c acc grid_state row =
    if r = 0 then acc
    else if c = 0 then
      let next_state = match grid_state with x :: xs -> xs | [] -> [] in
      calc (r - 1) n acc next_state ""
    else if c = n then
      let next_row = match grid_state with x :: xs -> x | [] -> "" in
      let ch = next_row.[c - 1] in
      if ch = '.' then calc r (c - 1) acc grid_state next_row
      else
        calc r (c - 1)
          ([ flatten r c (val_of_ch ch) ] :: acc)
          grid_state next_row
    else
      let ch = row.[c - 1] in
      if ch = '.' then calc r (c - 1) acc grid_state row
      else calc r (c - 1) ([ flatten r c (val_of_ch ch) ] :: acc) grid_state row
  in
  calc n n [] grid ""

(*the below function consolidates above utilities to create the complete set of clauses representing the Sudoku puzzle *)
let clauses =
  essential grid @ row_clauses grid @ col_clauses grid @ specific_clues grid
  @ subgrid_clauses grid

(*clauses is a list of list of integers where the inner list represents an or of literals, and 
the outer list represents an and of such clauses.So we use printlist and printer to print in the intended format*)
let rec printlist ls =
  match ls with
  | [] -> ()
  | x :: xs ->
      print_int x;
      print_char ' ';
      printlist xs

let rec printer clauses =
  match clauses with
  | [] -> ()
  | x :: xs ->
      printlist x;
      print_endline "0";
      printer xs

let num_clauses = List.length clauses

(*although Z3 does not solely rely on the number of clauses or literals that we provide, 
a)it provides an idea of the problem's complexity and 
b) the assignment's statement contains this,so better to follow ,so we print them in the correct format*)
let () =
  print_string "p cnf ";
  print_int num_vars;
  print_char ' ';
  print_int num_clauses;
  print_endline "";
  printer clauses