local M = {}

-- Keep BufWritePost (in particular LSP didSave) and any other write hooks.
function M.write_without_format()
    local buf = vim.api.nvim_get_current_buf()
    local previous = vim.b[buf].disable_autoformat
    vim.b[buf].disable_autoformat = true
    local ok, err = pcall(vim.cmd.write)
    if vim.api.nvim_buf_is_valid(buf) then
        vim.b[buf].disable_autoformat = previous
    end
    if not ok then
        error(err, 0)
    end
end

M.keymap = {
    { "<leader>W", M.write_without_format, desc = "Save without format" },
    {
        "<leader>lf",
        function()
            require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        desc = "Format Document",
        mode = { "n", "v" },
    },
}

function M.setup()
    require("conform").setup({
        formatters_by_ft = {
            -- Run goimports first (fixes imports), then gofumpt (stricter formatting)
            go = { "goimports", "gofumpt" },
            lua = { "stylua" },
            rust = { "rustfmt" },

            -- Common config/data formats
            json = { "prettier", stop_after_first = true },
            jsonc = { "prettier", stop_after_first = true },
            yaml = { "prettier", stop_after_first = true },
            toml = { "taplo" },

            -- Keep explicit formatting available even in large-file mode.
            bigfile = function(buf)
                local ft = vim.b[buf].bigfile_ft
                return require("conform").formatters_by_ft[ft] or { "trim_whitespace" }
            end,

            -- Fallback: trim trailing whitespace on any filetype without a formatter
            ["_"] = { "trim_whitespace" },
        },

        formatters = {
            goimports = {
                -- Group this module's imports after third-party ones,
                -- mirroring gopls' "local" setting. Resolved from the file
                -- being formatted, not the current buffer (async format may
                -- run after a buffer switch).
                prepend_args = function(_, ctx)
                    local go_module = require("lang.go.module")
                    local mod = go_module.module_path(ctx.dirname or vim.fs.dirname(ctx.filename))
                    return mod and { "-local", mod } or {}
                end,
            },
        },

        -- Format on save; lsp_format = "fallback" means: use LSP only when no
        -- conform formatter is configured for the filetype (e.g. for unknown types).
        format_on_save = function(bufnr)
            -- Go formats asynchronously AFTER save instead: goimports' import
            -- resolution can exceed any sync timeout on a cold cache, and
            -- saving must never block.
            local ft = vim.bo[bufnr].filetype
            if vim.g.review_mode or vim.b[bufnr].disable_autoformat or ft == "bigfile" or ft == "go" then
                return
            end
            return { timeout_ms = 2000, lsp_format = "fallback" }
        end,
        format_after_save = function(bufnr)
            if vim.g.review_mode or vim.b[bufnr].disable_autoformat or vim.bo[bufnr].filetype ~= "go" then
                return
            end
            return { lsp_format = "fallback" }
        end,

        -- Only notify on actual errors, not when no formatter is found
        notify_on_error = true,
        notify_no_formatters = false,
    })
end

return M
