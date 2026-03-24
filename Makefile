make:
	ocamlc -o sudoku2cnf sudoku2cnf.ml
	ocamlc -o sol2grid sol2grid.ml
	ocamlc -o helper helper.ml
	ocamlc -o helper2 helper2.ml
run: make
		./sudoku2cnf < input.txt > problem.cnf && \
		z3 -dimacs problem.cnf > sat1.txt && \
		./sol2grid < sat1.txt > output.txt && \
		if grep -q . output.txt; then \
			./helper < output.txt >> problem.cnf && \
			z3 -dimacs problem.cnf > sat2.txt && \
			./helper2 < sat2.txt > verdict.txt ; \
		else \
			echo "IMPOSSIBLE" > verdict.txt ; \
		fi; 
clean:
	rm -f sat1.txt sat2.txt sat_output.txt problem.cnf
	rm -f sudoku2cnf sol2grid helper helper2
	rm -f *.cmi *.cmo
	rm -f output.txt verdict.txt
