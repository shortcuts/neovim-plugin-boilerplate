.SUFFIXES:
.PHONY: all test deps documentation lint luals luals-ci luals-install setup

NVIM ?= nvim

LUA_LS_VERSION := $(shell cat .luals-version)
LUA_LS_TARGET := $(shell uname -s | tr '[:upper:]' '[:lower:]')-$(shell uname -m | sed -e 's/x86_64/x64/' -e 's/aarch64/arm64/')
LUA_LS_DIR := .ci/lua-ls/$(LUA_LS_VERSION)

all: documentation lint luals test

# runs all the test files.
test: deps
	$(NVIM) --version | head -n 1 && echo ''
	$(NVIM) --headless --noplugin -u ./scripts/minimal_init.lua \
		-c "lua require('mini.test').setup()" \
		-c "lua MiniTest.run({ execute = { reporter = MiniTest.gen_reporter.stdout({ group_depth = 2 }) } })"

# runs all the test files on the given version, e.g. `make test-0.10.4` or `make test-nightly`, `bob` must be installed.
test-%:
	bob install $*
	$(MAKE) test NVIM="bob run $*"

# installs `mini.nvim`, used for both the tests and documentation.
deps: deps/mini.nvim

deps/mini.nvim:
	git clone --depth 1 --branch stable https://github.com/nvim-mini/mini.nvim deps/mini.nvim

# generates the documentation.
documentation: deps
	$(NVIM) --headless --noplugin -u ./scripts/minimal_init.lua -c "lua require('mini.doc').generate()" -c "qa!"

# performs a lint check and fixes issue if possible, following the config in `stylua.toml`.
lint:
	stylua . -g '*.lua' -g '!deps/' -g '!nightly/'

# performs the static analysis, `lua-language-server` must be in the `PATH`.
luals-ci:
	lua-language-server --configpath .luarc.json --logpath .ci/lua-ls/log --check .

# installs the `lua-language-server` version set in `.luals-version`.
luals-install: $(LUA_LS_DIR)/bin/lua-language-server

$(LUA_LS_DIR)/bin/lua-language-server:
	mkdir -p $(LUA_LS_DIR)
	curl -sfL "https://github.com/LuaLS/lua-language-server/releases/download/$(LUA_LS_VERSION)/lua-language-server-$(LUA_LS_VERSION)-$(LUA_LS_TARGET).tar.gz" | tar xzf - -C $(LUA_LS_DIR)

# installs `lua-language-server` before performing the static analysis.
luals: luals-install
	PATH="$(CURDIR)/$(LUA_LS_DIR)/bin:$$PATH" $(MAKE) luals-ci

# setup
setup:
	./scripts/setup.sh
