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

return M
