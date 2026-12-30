if vim.fn.has("nvim-0.13") == 0 then
    vim.notify("Error: Neovim >= 0.13 is required", vim.log.levels.ERROR)
    return
end

vim.loader.enable()

vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.g.no_plugin_maps = true
vim.g.review_mode = vim.env.NVIM_MODE == "review"

local load = require("core.load")
load.now("core.bigfile")
load.now("plugins")
