ROM = build/ballistic.bin

$(ROM): src/ballistic.asm tools/gen.py
	@mkdir -p build
	python3 tools/gen.py
	dasm src/ballistic.asm -Isrc -f3 -o$(ROM) -lbuild/ballistic.lst -sbuild/ballistic.sym

run: $(ROM)
	open -a Stella $(CURDIR)/$(ROM)

test: $(ROM)
	python3 tools/test.py

clean:
	rm -rf build src/gen_*.inc

.PHONY: run test clean
