local git = require("core.worktree").git
local M = {}

local function failed(result)
    if result.code ~= 0 then
        vim.notify(vim.trim(result.stderr), vim.log.levels.ERROR)
        return true
    end
end

-- Use a fixed merge base for the list and all its previews, even if the
-- agent commits again. Local-only repositories can still review against HEAD.
local function with_base(root, ref, callback)
    git(root, { "merge-base", "--end-of-options", "HEAD", ref or "origin/HEAD" }, function(result)
        if result.code == 0 then
            callback(vim.trim(result.stdout), ref or "origin/HEAD")
        elseif ref then
            vim.notify("Cannot find merge base with " .. ref, vim.log.levels.ERROR)
        else
            git(root, { "rev-parse", "--verify", "HEAD" }, function(head)
                if not failed(head) then
                    callback(vim.trim(head.stdout), "HEAD")
                end
            end)
        end
    end)
end

function M.changes(root, ref, path, callback)
    with_base(root, ref, function(base, label)
        local tracked =
            { "diff", "--no-ext-diff", "--no-textconv", "--no-renames", "--name-status", "-z", base, "--", path }
        local others = { "ls-files", "--others", "--exclude-standard", "-z", "--", path }
        local entries = {}
        local function add(status, file)
            table.insert(entries, { status = status, path = file, label = status .. "  " .. file })
        end
        git(root, tracked, function(result)
            if failed(result) then
                return
            end
            for status, file in result.stdout:gmatch("([^%z]+)%z([^%z]+)%z") do
                add(status, file)
            end
            git(root, others, function(untracked)
                if failed(untracked) then
                    return
                end
                for file in untracked.stdout:gmatch("[^%z]+") do
                    add("?", file)
                end
                callback(entries, base, label)
            end)
        end)
    end)
end

function M.diff(root, base, entry, callback)
    local args = { "diff", "--no-color", "--no-ext-diff", "--no-textconv", "--no-renames" }
    local untracked = entry.status == "?"
    if untracked then
        local stat = vim.uv.fs_lstat(vim.fs.joinpath(root, entry.path))
        if not stat or stat.type ~= "file" or stat.size > 2 * 1024 * 1024 then
            return callback({ "Preview skipped for a missing, special or large untracked file." })
        end
        vim.list_extend(args, { "--no-index", "--", "/dev/null", entry.path })
    else
        vim.list_extend(args, { base, "--", entry.path })
    end
    return git(root, args, function(result)
        -- git diff --no-index returns 1 for a successful comparison with changes.
        local ok = result.code == 0 or (untracked and result.code == 1)
        local output = ok and result.stdout or result.stderr
        callback(vim.split(output ~= "" and output or "No changes on disk", "\n", { plain = true, trimempty = true }))
    end)
end

return M
