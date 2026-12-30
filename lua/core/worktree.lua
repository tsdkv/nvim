local M = {}
local roots = {}

-- Ask Git once per marker. A linked worktree has a .git file, and an
-- empty .git directory inside a service can shadow the actual repository.
function M.root(dir)
    local marker = vim.fs.root(dir, ".git")
    if not marker or vim.fn.executable("git") == 0 then
        return
    end
    if not roots[marker] then
        local result = vim.system({ "git", "-C", marker, "rev-parse", "--show-toplevel" }, { text = true }):wait(1000)
        if result.code == 0 then
            roots[marker] = result.stdout:gsub("\n$", "")
        end
    end
    return roots[marker]
end

-- A file opened by an absolute path can belong to a different checkout
-- than the active tab. Scratch diff buffers carry their original root.
function M.current()
    if vim.b.review_root then
        return vim.b.review_root
    end
    local file = vim.api.nvim_buf_get_name(0)
    if file ~= "" and vim.bo.buftype == "" then
        return M.root(vim.fn.resolve(file))
    end
    return M.root(vim.fn.getcwd())
end

-- Git output may contain NUL-delimited filenames. Keep it as bytes and
-- always pass paths as literal arguments, including brackets and spaces.
function M.git(root, args, callback)
    local cmd = { "git", "--no-optional-locks", "--literal-pathspecs", "-C", root }
    vim.list_extend(cmd, args)
    return vim.system(cmd, {}, vim.schedule_wrap(callback))
end

function M.list(root, callback)
    M.git(root, { "worktree", "list", "--porcelain", "-z" }, function(result)
        if result.code ~= 0 then
            return vim.notify(vim.trim(result.stderr), vim.log.levels.ERROR)
        end
        local trees = {}
        for record in vim.gsplit(result.stdout, "\0\0", { plain = true, trimempty = true }) do
            local fields = {}
            for field in vim.gsplit(record, "\0", { plain = true }) do
                local key, value = field:match("^(%S+) ?(.*)$")
                fields[key] = value
            end
            if not fields.bare and not fields.prunable and vim.fn.isdirectory(fields.worktree) == 1 then
                local branch = fields.branch and fields.branch:gsub("^refs/heads/", "") or fields.HEAD:sub(1, 8)
                table.insert(trees, { path = fields.worktree, branch = branch, locked = fields.locked ~= nil })
            end
        end
        callback(trees)
    end)
end

function M.open(path, relative)
    if vim.fn.isdirectory(path) == 0 then
        return vim.notify("Worktree no longer exists", vim.log.levels.WARN)
    end
    local service = relative and vim.fs.joinpath(path, relative)
    local dir = service and vim.fn.isdirectory(service) == 1 and service or path
    vim.cmd.tabnew()
    vim.api.nvim_cmd({ cmd = "tcd", args = { dir }, magic = { file = false } }, {})
    vim.api.nvim_cmd({ cmd = "edit", args = { dir }, magic = { file = false } }, {})
end

return M
