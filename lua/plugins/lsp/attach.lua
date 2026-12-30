local keymap = require("core.keymap")

local M = {}

local function keymaps(bufnr)
    keymap({
        {
            "grd",
            function()
                require("plugins.telescope").ensure_setup()
                require("telescope.builtin").lsp_definitions()
            end,
            desc = "Go to Definition",
        },
        { "gD", vim.lsp.buf.declaration, desc = "Go to Declaration" },
        {
            "gri",
            function()
                require("plugins.telescope").ensure_setup()
                require("telescope.builtin").lsp_implementations()
            end,
            desc = "Go to Implementation",
        },
        {
            "grr",
            function()
                require("plugins.telescope").ensure_setup()
                require("telescope.builtin").lsp_references({ initial_mode = "normal" })
            end,
            desc = "Go to References",
        },
        {
            "grt",
            function()
                require("plugins.telescope").ensure_setup()
                require("telescope.builtin").lsp_type_definitions()
            end,
            desc = "Go to Type Definition",
        },

        {
            "<leader>lh",
            function()
                vim.lsp.buf.hover({ border = "rounded" })
            end,
            desc = "Hover Documentation",
        },
        {
            "<leader>lk",
            function()
                vim.lsp.buf.signature_help({ border = "rounded" })
            end,
            desc = "Signature Help",
        },
        {
            "<leader>ls",
            function()
                require("plugins.telescope").ensure_setup()
                require("telescope.builtin").lsp_document_symbols()
            end,
            desc = "Document Symbols",
        },
        {
            "<leader>ld",
            function()
                local enabled = vim.diagnostic.is_enabled({ bufnr = bufnr })
                vim.diagnostic.enable(not enabled, { bufnr = bufnr })
            end,
            desc = "Toggle Diagnostics",
        },

        { "<leader>dd", vim.diagnostic.open_float, desc = "Line Diagnostics" },
        { "<leader>dq", vim.diagnostic.setloclist, desc = "Diagnostics List" },
        {
            "[d",
            function()
                vim.diagnostic.jump({ count = -1, float = true })
            end,
            desc = "Previous Diagnostic",
        },
        {
            "]d",
            function()
                vim.diagnostic.jump({ count = 1, float = true })
            end,
            desc = "Next Diagnostic",
        },
        {
            "[e",
            function()
                vim.diagnostic.jump({ count = -1, severity = vim.diagnostic.severity.ERROR, float = true })
            end,
            desc = "Previous Error",
        },
        {
            "]e",
            function()
                vim.diagnostic.jump({ count = 1, severity = vim.diagnostic.severity.ERROR, float = true })
            end,
            desc = "Next Error",
        },
        { "<leader>lR", "<cmd>lsp restart<cr>", desc = "Restart attached LSP clients" },
    }, bufnr)
end

local function inlay_hints(bufnr)
    keymap({
        {
            "<leader>li",
            function()
                local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr })
                vim.lsp.inlay_hint.enable(not enabled, { bufnr = bufnr })
            end,
            desc = "Toggle Inlay Hints",
        },
    }, bufnr)
end

local highlight_group = vim.api.nvim_create_augroup("LspDocumentHighlight", { clear = true })
local highlight_method = "textDocument/documentHighlight"

local function document_highlight(buf)
    vim.api.nvim_create_autocmd("CursorHold", {
        group = highlight_group,
        buf = buf,
        callback = vim.lsp.buf.document_highlight,
    })
    vim.api.nvim_create_autocmd({ "CursorMoved", "InsertEnter" }, {
        group = highlight_group,
        buf = buf,
        callback = vim.lsp.buf.clear_references,
    })
    vim.api.nvim_create_autocmd("LspDetach", {
        group = highlight_group,
        buf = buf,
        callback = function(ev)
            -- The departing client can still be listed during LspDetach.
            for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf, method = highlight_method })) do
                if client.id ~= ev.data.client_id then
                    return
                end
            end
            vim.lsp.util.buf_clear_references(buf)
            vim.api.nvim_clear_autocmds({ group = highlight_group, buf = buf })
            vim.b[buf].lsp_doc_highlight_added = nil
        end,
    })
end

M.on_attach = function(client, bufnr)
    -- Prevent duplicate keymap registrations when multiple LSPs attach to the same buffer
    if not vim.b[bufnr].lsp_keymaps_added then
        vim.b[bufnr].lsp_keymaps_added = true
        keymaps(bufnr)
    end

    if client:supports_method("textDocument/inlayHint", bufnr) then
        if not vim.b[bufnr].lsp_inlay_hints_added then
            vim.b[bufnr].lsp_inlay_hints_added = true
            inlay_hints(bufnr)
        end
    end

    if vim.bo[bufnr].filetype ~= "bigfile" and client:supports_method(highlight_method, bufnr) then
        if not vim.b[bufnr].lsp_doc_highlight_added then
            vim.b[bufnr].lsp_doc_highlight_added = true
            document_highlight(bufnr)
        end
    end
end

return M
