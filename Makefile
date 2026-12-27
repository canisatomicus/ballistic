ROM = build/ballistic.bin
SYM = build/ballistic.sym

# The ROM is in git but the symbols are not, so a fresh clone must build them for `make test`.
$(ROM) $(SYM): src/ballistic.asm tools/gen.py
	@mkdir -p build
	python3 tools/gen.py
	dasm src/ballistic.asm -Isrc -f3 -o$(ROM) -lbuild/ballistic.lst -s$(SYM)

run: $(ROM)
	open -a Stella $(CURDIR)/$(ROM)

test: $(ROM) $(SYM)
	python3 tools/test.py

clean:
	rm -rf build src/gen_*.inc

.PHONY: run test clean
