RUNTIME ?= bun
ELISCRIPT_BUILD ?= $(if $(wildcard node_modules/.bin/eliscript-build),node_modules/.bin/eliscript-build,eliscript-build)
ELISCRIPT_CHECK ?= $(if $(wildcard node_modules/.bin/eliscript-check),node_modules/.bin/eliscript-check,eliscript-check)
ELISCRIPT_TEST ?= $(if $(wildcard node_modules/.bin/eliscript-test),node_modules/.bin/eliscript-test,eliscript-test)

.PHONY: install build check test smoke clean serve mcp install-macos

install:
	$(RUNTIME) install

build:
	$(ELISCRIPT_BUILD) --config eliscript.json

check:
	$(ELISCRIPT_CHECK) --json --config eliscript.json

test: build
	$(ELISCRIPT_TEST) --root . tests

smoke: build
	./bin/fakellm smoke

install-macos: build
	./bin/fakellm service install --with-menubar

clean:
	rm -rf dist .eliscript-cache

serve: build
	./bin/fakellm serve

mcp: build
	./bin/fakellm mcp
