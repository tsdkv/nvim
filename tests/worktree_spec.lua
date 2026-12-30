local review = require("core.review")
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

    local function changes(ref, path)
        local entries, sha, label
        review.changes(linked, ref, path, function(...)
            entries, sha, label = ...
        end)
        assert.is_true(vim.wait(2000, function()
            return entries ~= nil
        end))
        return entries, sha, label
    end

    local function diff(sha, entry)
        local lines
        review.diff(linked, sha, entry, function(result)
            lines = result
        end)
        assert.is_true(vim.wait(2000, function()
            return lines ~= nil
        end))
        return lines
    end

    it("includes committed, staged, deleted and untracked files without changing the index", function()
        local original = git(root, "rev-parse", "HEAD")
        git(root, "update-ref", "refs/remotes/origin/main", original)
        git(root, "symbolic-ref", "refs/remotes/origin/HEAD", "refs/remotes/origin/main")
        vim.fn.writefile({ "committed" }, linked .. "/committed.txt")
        git(linked, "add", "committed.txt")
        git(linked, "commit", "-qm", "change")
        vim.fn.writefile({ "staged" }, linked .. "/staged.txt")
        git(linked, "add", "staged.txt")
        vim.fn.delete(linked .. "/service/file [1].txt")
        vim.fn.writefile({ "untracked" }, linked .. "/new file.txt")
        local before = git(linked, "diff", "--cached")
        local entries, sha, label = changes()
        assert.are.equal("origin/HEAD", label)
        assert.are.equal(original, sha)
        local statuses = {}
        for _, entry in ipairs(entries) do
            statuses[entry.path] = entry.status
            if entry.status == "?" then
                assert.is_true(vim.list_contains(diff(sha, entry), "+untracked"))
            elseif entry.status == "D" then
                assert.is_true(vim.list_contains(diff(sha, entry), "-original"))
            end
        end
        assert.are.same({
            ["committed.txt"] = "A",
            ["service/file [1].txt"] = "D",
            ["staged.txt"] = "A",
            ["new file.txt"] = "?",
        }, statuses)
        assert.are.equal(before, git(linked, "diff", "--cached"))
    end)

    it("uses HEAD without a remote and matches paths literally", function()
        local entries, _, label = changes()
        assert.are.equal("HEAD", label)
        assert.are.same({}, entries)
        vim.fn.writefile({ "changed" }, linked .. "/service/file [1].txt")
        vim.fn.writefile({ "unrelated" }, linked .. "/service/file 1.txt")
        local filtered, sha = changes("main", "service/file [1].txt")
        assert.are.equal(1, #filtered)
        assert.is_true(vim.list_contains(diff(sha, filtered[1]), "+changed"))
    end)
end)
