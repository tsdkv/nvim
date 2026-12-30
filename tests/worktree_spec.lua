local worktree = require("core.worktree")

local function git(dir, ...)
    local cmd = {
        "git",
        "-C",
        dir,
        "-c",
        "core.hooksPath=/dev/null",
        "-c",
        "commit.gpgSign=false",
        "-c",
        "user.email=test@example.invalid",
        "-c",
        "user.name=test",
    }
    vim.list_extend(cmd, { ... })
    local result = vim.system(cmd, { text = true }):wait()
    assert.are.equal(0, result.code, result.stderr)
    return vim.trim(result.stdout)
end

describe("Git worktrees", function()
    local base, root, linked, cwd

    before_each(function()
        cwd = vim.fn.getcwd()
        base = vim.fn.tempname()
        root, linked = base .. "/main", base .. "/agent %copy"
        vim.fn.mkdir(root .. "/service", "p")
        git(root, "init", "-q", "-b", "main")
        vim.fn.writefile({ "original" }, root .. "/service/file [1].txt")
        git(root, "add", ".")
        git(root, "commit", "-qm", "base")
        git(root, "worktree", "add", "-q", "--detach", linked)
    end)

    after_each(function()
        vim.api.nvim_set_current_dir(cwd)
        vim.fn.delete(base, "rf")
    end)

    it("keeps a locked, detached checkout and skips stale entries", function()
        git(root, "worktree", "lock", linked)
        git(root, "worktree", "add", "-q", "--detach", base .. "/gone")
        vim.fn.delete(base .. "/gone", "rf")
        local trees
        worktree.list(root, function(items)
            trees = items
        end)
        assert.is_true(vim.wait(2000, function()
            return trees ~= nil
        end))
        assert.are.same({
            { path = root, branch = "main", locked = false },
            { path = linked, branch = git(root, "rev-parse", "HEAD"):sub(1, 8), locked = true },
        }, trees)
    end)

    it("keeps the service and the original tab directory when switching", function()
        vim.api.nvim_set_current_dir(root .. "/service")
        worktree.open(linked, "service")
        local selected = vim.fn.getcwd()
        local current = worktree.current()
        vim.cmd.tabclose()
        assert.are.equal(linked .. "/service", selected)
        assert.are.equal(linked, current)
        assert.are.equal(root .. "/service", vim.fn.getcwd())
    end)
end)
