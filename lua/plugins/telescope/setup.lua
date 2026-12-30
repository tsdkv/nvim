local M = {}

local function open_trouble(...)
    require("core.load").ensure("plugins.trouble")
    return require("trouble.sources.telescope").open(...)
end

function M.setup()
    local ts = require("telescope")
    ts.setup({
        defaults = {
            prompt_prefix = "",
            selection_caret = "  ",
            path_display = { "truncate" },
            sorting_strategy = "ascending",
            layout_config = {
                horizontal = {
                    prompt_position = "top",
                    preview_width = 0.55,
                },
                vertical = {
                    prompt_position = "top",
                    mirror = true,
                },
            },
            mappings = {
                i = {
                    ["<C-f>"] = function(...)
                        return require("telescope.actions").to_fuzzy_refine(...)
                    end,
                    ["<c-t>"] = open_trouble,
                },
                n = {
                    ["<c-t>"] = open_trouble,
                },
            },
        },
        extensions = {
            fzf = {
                fuzzy = true,
                override_generic_sorter = true,
                override_file_sorter = true,
                case_mode = "smart_case",
            },
            ["ui-select"] = {
                require("telescope.themes").get_dropdown({
                    winblend = 10,
                    borderchars = {
                        prompt = { "─", "│", " ", "│", "╭", "╮", "│", "│" },
                        results = { "─", "│", "─", "│", "├", "┤", "╯", "╰" },
                        preview = { "─", "│", "─", "│", "╭", "╮", "╯", "╰" },
                    },
                }),
            },
        },
    })
    -- A missing native build should not disable the other extensions.
    for _, name in ipairs({ "bookmarks", "fzf", "ui-select" }) do
        require("core.load").now(function()
            ts.load_extension(name)
        end, "telescope extension " .. name)
    end
end

return M
