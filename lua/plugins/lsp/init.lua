local M = {}
local servers = { "gopls", "lua_ls", "rust_analyzer" }

-- vim.lsp.enable() would also start clients for other loaded checkouts.
local function start_for_buffer()
    local buf = vim.api.nvim_get_current_buf()
    local ft = vim.bo[buf].filetype
    for _, name in ipairs(servers) do
        local config = vim.deepcopy(vim.lsp.config[name])
        if vim.bo[buf].buftype == "" and vim.list_contains(config.filetypes, ft) then
            local function start(root)
                if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == ft then
                    config.root_dir = root
                    vim.lsp.start(config, { bufnr = buf })
                end
            end
            if type(config.root_dir) == "function" then
                return config.root_dir(buf, start)
            end
            return start(config.root_dir or vim.fs.root(buf, config.root_markers))
        end
    end
    vim.notify("No language server configured for this buffer", vim.log.levels.INFO)
end

function M.setup()
    require("plugins.lsp.idle").setup(servers, 60000)
    vim.diagnostic.config({
        signs = true,
        underline = true,
        update_in_insert = false,
        severity_sort = true,
        virtual_text = { prefix = "●", spacing = 4 },
        float = { border = "rounded", source = true, header = "", prefix = "" },
    })

    vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("UserLspAttach", { clear = true }),
        callback = function(ev)
            local client = vim.lsp.get_client_by_id(ev.data.client_id)
            if client then
                require("plugins.lsp.attach").on_attach(client, ev.buf)
            end
        end,
    })

    -- Neovim loads lsp/<name>.lua and starts clients for matching buffers.
    -- blink.cmp registers completion capabilities in its plugin script.
    if vim.g.review_mode then
        vim.api.nvim_create_user_command("ReviewLsp", start_for_buffer, { desc = "Start LSP for this buffer" })
        vim.keymap.set("n", "<leader>al", start_for_buffer, { desc = "Start LSP for this buffer" })
    else
        vim.lsp.enable(servers)
    end
end

return M
