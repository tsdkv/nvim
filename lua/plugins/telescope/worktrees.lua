local review = require("core.review")
local worktree = require("core.worktree")
local api = vim.api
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

local function preview(root, base)
    local job
    local function cancel()
        if job and not job:is_closing() then
            job:kill("sigterm")
        end
        job = nil
    end
    return require("telescope.previewers").new_buffer_previewer({
        title = "Changes on disk",
        teardown = cancel,
        define_preview = function(self, entry)
            cancel()
            local buf = self.state.bufnr
            job = review.diff(root, base, entry.value, function(lines)
                if self.state and self.state.bufnr == buf and api.nvim_buf_is_loaded(buf) then
                    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
                    require("telescope.previewers.utils").highlighter(buf, "diff")
                end
            end)
        end,
    })
end

local function show_diff(root, base, item)
    local buf = api.nvim_create_buf(false, true)
    vim.b[buf].review_root = root
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].filetype = "diff"
    vim.bo[buf].modifiable = false
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buf = buf, desc = "Close diff" })
    api.nvim_open_win(buf, true, { split = "right" })
    review.diff(root, base, item, function(lines)
        if api.nvim_buf_is_loaded(buf) then
            vim.bo[buf].modifiable = true
            api.nvim_buf_set_lines(buf, 0, -1, false, lines)
            vim.bo[buf].modifiable = false
            vim.bo[buf].readonly = true
        end
    end)
end

function M.changes(action, ref)
    local root = current_root()
    if not root then
        return
    end
    local path
    if action == "diff" then
        path = vim.fs.relpath(root, vim.fn.resolve(api.nvim_buf_get_name(0)))
        if not path or vim.bo.buftype ~= "" then
            return vim.notify("Select a file in this worktree", vim.log.levels.INFO)
        end
    end
    local win, buf = api.nvim_get_current_win(), api.nvim_get_current_buf()
    review.changes(root, ref, path, function(entries, base, label)
        if win ~= api.nvim_get_current_win() or buf ~= api.nvim_get_current_buf() then
            return
        end
        if #entries == 0 then
            return vim.notify("No changes on disk against " .. label, vim.log.levels.INFO)
        end
        if path then
            return show_diff(root, base, entries[1])
        end
        local title = action == "files" and "Open file" or "Review diff"
        pick(title .. " · " .. label, entries, preview(root, base), function(item)
            local file = vim.fs.joinpath(root, item.path)
            if action == "files" and item.status ~= "D" and vim.fn.filereadable(file) == 1 then
                api.nvim_cmd({ cmd = "edit", args = { file }, magic = { file = false } }, {})
            else
                show_diff(root, base, item)
            end
        end)
    end)
end

return M
