-- Plenary starts each spec in a separate process. Use the current checkout
-- even when VIMINIT only loads the test runner from another worktree.
vim.opt.shadafile = "NONE"
vim.opt.runtimepath:prepend(vim.fn.getcwd())
dofile("init.lua")
print(debug.getinfo(require("core.load").now, "S").source)
