-- Plugin-free keymaps only. Plugin-specific maps live next to their plugin file.
vim.keymap.set("n", "<leader>w", "<cmd>w<cr>", { desc = "Save File" })
vim.keymap.set("n", "<leader>qq", "<cmd>q<cr>", { desc = "Quit Neovim" })
vim.keymap.set("v", "<", "<gv", { desc = "Indent Left (Keep Selection)" })
vim.keymap.set("v", ">", ">gv", { desc = "Indent Right (Keep Selection)" })
vim.keymap.set("n", "<leader>x", "<cmd>bd<cr>", { desc = "Delete Buffer" })

-- UI toggles (<leader>u — group label in plugins/which-key.lua)
vim.keymap.set("n", "<leader>un", function()
    vim.opt.relativenumber = not vim.opt.relativenumber:get()
end, { desc = "Toggle Relative Numbers" })

vim.keymap.set("n", "<leader>uw", function()
    vim.opt.wrap = not vim.opt.wrap:get()
end, { desc = "Toggle Wrap" })

vim.keymap.set("n", "<leader>us", function()
    vim.opt.spell = not vim.opt.spell:get()
end, { desc = "Toggle Spell Check" })

-- UI2: view collapsed message logs
vim.keymap.set("n", "<leader>um", "g<", { desc = "View Collapsed Messages" })
