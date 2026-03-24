## SUDOKU SOLVER USING Z3-SAT SOLVER and OCAML
### COL226 - ASSIGNMENT 1 - 2024CS10924

## REQUIREMENTS:
1. OCaml Compiler (version 5.4.0)
2. Z3-SAT Solver (version 4.15.4)
3. OS: Linux/MacOS 

## USAGE METHOD

Specify the input in input.txt as a sudoku question.

**-> INPUT FORMAT:**
The input sudoku should be provided in input.txt file in the following format:
- Each line represents a row of the sudoku grid.
- no spaces between numbers.
- Use '.' to represent empty cells.
- For 9x9 sudoku, use digits 1-9.
- For 16x16 sudoku, use digits 0-9 and letters A-F

**->OUTPUT FORMAT:**
output.txt file will contain the solved sudoku grid in the same format as input.
verdict.txt file will contain either "UNIQUE" or "MULTIPLE SOLUTIONS" or "IMPOSSIBLE" based on the solution status.

### SOLVE AND CHECK FOR SOLUTIONS:
```bash
make      # This compiles the ocaml code and generates the cmo and cmi files
make run  # This runs the code and z3 solver twice and gives the solution of sudoku in output.txt if exists, and also writes to verdict.txt if it's a unique solution or multiple solutions exist
```

### Clean up generated files:
```bash
make clean #This removes all intermediate generated files (executables, intermediate files),output.txt, verdict.txt 
```
## FILE STRUCTURE:
```
COL226-Ass1-2024CS10924/
├── helper.ml
├── helper2.ml
├── Makefile
├── README.md
├── sol2grid.ml
└── sudoku2cnf.ml      
```
## METHODOLOGY (HIGH LEVEL IDEA)

The purpose of the project is to write Idiomatic Ocaml code which converts a given sudoku puzzles into dimacs formatted cnf input which can be fed to a Z3-Sat solver and converts the output of Z3-Sat solver back to sudoku solution format.
**1.sudoku2cnf.ml**: This module reads the input sudoku from input.txt file, and based on the size and data of the sudoku puzzle (NxN), it generates the dimacs formatted cnf clauses which are written to problem.cnf file.
**2.sol2grid.ml**: This module is responsible for converting the output of z3-sat solver back to sudoku solution format.
3. **helper.ml**: This module is used only to detect multiple solutions by instantiating another z3-sat solver input with an additional clause negating the previous solution.
4. **helper2.ml**: This is a simple module which finally writes the type of solution (Unique/Multiple) to the output file.

### The Makefile provides the following commands:
1. **make**: Compiles all OCaml modules and generates executables.
3. **make run**: Runs the solver and checks if the solution is unique or if multiple solutions exist.
4. **make clean**: Removes all generated files including executables, intermediate files, and solver outputs

### More details about the modules used:

### 1. sudoku2cnf.ml:

This module reads the input sudoku from input.txt file, and based on the size of the sudoku (NxN), it generates the dimacs formatted cnf clauses which are written to problem.cnf file.

To do so, we define a general clause f(r,c,v) which represents the truth value of "Cell at row r and column c contains value v".

#### Notation:
- n = size of subgrid=3 or 4 here
- N = n*n = size of sudoku grid = 9 or 16 here
Our target is to generate a conjunctive normal form (CNF) formula using these clauses (and of or of literals).

#### The clauses are generated based on the following rules:

**a. Each cell must contain at least one number.**
- (i.e., for each cell (i,j), the f(i,j,1) V f(i,j,2) V ... V f(i,j,N))

**b. Each cell must contain at most one number.**
- (i.e., for each cell (i,j), for all pairs of numbers (k1,k2) with k1 < k2, we add the clause !f(i,j,k1) V !f(i,j,k2), as in at least one of them must be false)

**c. Each number must appear at most once in each row.**
- (i.e for each row i and number k, for all pairs of columns (j1,j2) with j1 < j2, we add the clause !f(i,j1,k) V !f(i,j2,k), as in at least one of them must be false)

**d. Each number must appear at least once in each row.**
- (i.e for each row i and number k, we add the clause f(i,1,k) V f(i,2,k) V ... V f(i,N,k))

**e. Each number must appear at most once in each column.**
- (i.e for each column j and number k, for all pairs of rows (i1,i2) with i1 < i2, we add the clause !f(i1,j,k) V !f(i2,j,k), as in at least one of them must be false)

**f. Each number must appear at least once in each column.**
- (i.e for each column j and number k, we add the clause f(1,j,k) V f(2,j,k) V ... V f(N,j,k))

**g. Each number must appear at most once in each sub-grid.**
- To do this elegantly we flatten the subgrid coordinates (map the subgrid starting at (sr,sc) to a 1D array of size N). A cell (r,c) in subgrid starting at (sr,sc) is mapped to index (r-sr)*n + (c-sc)+1, call this index as idx.
- For each sub-grid starting at (sr,sc) and number k, for all pairs of indices (idx1,idx2) with idx1 < idx2, we add the clause !f(sr + (idx1-1)/n+1, sc + (idx1-1)%n+1, k) V !f(sr + (idx2-1)/n+1, sc + (idx2-1)%n+1, k), meaning at least one of them must be false.

**h. Each number must appear at least once in each sub-grid.**
- It is not required to flatten the subgrid here. For each sub-grid starting at (sr,sc) and number k, we add the clause f(sr,sc,k) V f(sr,sc+1,k) V ... V f(sr+n-1,sc+n-1,k) by performing a tail recursion over the cells in the subgrid.

Note that after above clauses are generated,the z3 solver is run for the first time.
Note that for a 9x9 sudoku, we create about 11,000 clauses and for a 16x16 sudoku, we create about 1,18,000 clauses, and for a non-cold start,the entire pipeline works in less than half a second.
### 2 sol2grid.ml:
This module reads the output of z3-sat solver from sat1.txt file, and converts the satisfying assignment back to sudoku solution format.
How?
- we first parse the first line to check if the status is "satisfiable" or "unsatisfiable. Note that here I've assumed that z3 solver outputs are almost consistent, as in the first line always denotes the status. The assumption I made here is that if character 'U' occurs in line 1, it cannot be "SATISFIABLE".This is consistent with the format of many relevant versions of z3.
- if "unsatisfiable", we do not write anything to output.txt file, as there is no solution.
- if "satisfiable", we parse the second line to get the list of assigned variables.
- for each positive variable v in the line, we decode it back to (r,c,val) and fill the sudoku grid accordingly.
- finally we write the sudoku solution to output.txt file.
- the implementation here is easy and direct as the order in which the variables were assigned is same as the order in which we filled the grid.

### 3. helper.ml:
This module is used to detect multiple solutions in the case when the first z3-sat solver run gives a satisfying assignment.
To do this, we perform the following steps:
- we generate a new clause which negates the previous solution . i.e.
if the previous solution had cell:
(r1,c1) = v1
(r2,c2) = v2
...
(rN,cN) = vN

then we add the clause to the existing problem.cnf:
!f(r1,c1,v1) V !f(r2,c2,v2) V ... V !f(rN,cN,vN)

- this clause ensures that the new solution found by z3-sat solver (if any) is different from the previous solution.
- we append this new clause to problem.cnf file.
- note that it is not essential to update the header line of problem.cnf file with new number of clauses, as z3-sat solver does not rely solely on the the header line to determine the number of clauses,it uses header line as a hint for optimization only. The solver will read until EOF to get all clauses.
Note that after above steps, the  z3-sat solver is run again on updated problem.cnf file.
### 4. helper2.ml:
once the second z3-sat solver is run on updated problem.cnf file, we read its output from sat2.txt file.
- note that if the first solve of z3-sat solver was "unsatisfiable", then we do not run this module at all.
- also note that in the above case, there is no sudoku solution thus output.txt file will be empty,and the verdict.txt file will contain "IMPOSSIBLE".
- if the status is "unsatisfiable", then we write "UNIQUE" to verdict.txt file.
- if the status is "satisfiable", then we write "MULTIPLE SOLUTIONS" to verdict.txt file.
