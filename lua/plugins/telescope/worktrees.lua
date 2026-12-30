local worktree = require("core.worktree")
local M = {}

local function pick(title, entries, previewer, select)
    if #entries == 0 then
        return vim.notify("No results for " .. title, vim.log.levels.INFO)
    end
    require("telescope.pickers")
        .new({}, {
            prompt_title = title,
            finder = require("telescope.finders").new_table({
                results = entries,
                entry_maker = function(item)
                    local label = vim.fn.strtrans(item.label)
                    return { value = item, display = label, ordinal = label }
                end,
            }),
            sorter = require("telescope.config").values.generic_sorter({}),
            previewer = previewer,
            attach_mappings = function()
                require("telescope.actions.set").select:replace(function(prompt)
                    local entry = require("telescope.actions.state").get_selected_entry()
                    if entry then
                        require("telescope.actions").close(prompt)
                        select(entry.value)
                    end
                end)
                return true
            end,
        })
        :find()
end

local function current_root()
    local root = worktree.current()
    if not root then
        vim.notify("No Git worktree for this buffer", vim.log.levels.WARN)
    end
    return root
end

function M.switch()
    local root = current_root()
    if not root then
        return
    end
    local relative = vim.fs.relpath(root, vim.fn.resolve(vim.fn.getcwd()))
    worktree.list(root, function(trees)
        for _, tree in ipairs(trees) do
            local prefix = tree.path == root and "* " or "  "
            local lock = tree.locked and " [locked]" or ""
            tree.label = prefix .. tree.branch .. lock .. "  " .. tree.path
        end
        pick("Worktrees", trees, false, function(tree)
            worktree.open(tree.path, relative)
        end)
    end)
end

return M
