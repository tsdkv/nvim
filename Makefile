TESTS_DIR = tests

test: export VIMINIT ?= lua vim.cmd.packadd("plenary.nvim")
test:
	nvim --headless -i NONE --noplugin -c "PlenaryBustedDirectory $(TESTS_DIR) { minimal_init = 'tests/init.lua' }"

format:
	stylua .

.PHONY: test format
