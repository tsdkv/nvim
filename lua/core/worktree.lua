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

return M
