local M = {}

local function ms(value)
    return value and ("%.2fms"):format(value) or ""
end

function M.show(sort_by_cost)
    local load = require("core.load")
    local trace, timings = load.get_trace(), load.get_timings()
    if sort_by_cost then
        trace = vim.list_slice(trace)
        table.sort(trace, function(a, b)
            return (a.self_ms or 0) > (b.self_ms or 0)
        end)
    end
    local lines = { "Configuration Loader Trace", string.rep("=", 60), "" }
    local row = "%-10s %-9s %-30s %10s %10s %10s  %s"
    table.insert(lines, row:format("Status", "Planned", "Target", "Start", "Total", "Self", "Why"))

    local totals = { now = 0, later = 0, event = 0, filetype = 0, ensure = 0 }
    local total_ms = 0

    for _, entry in ipairs(trace) do
        local duration = entry.self_ms or 0
        total_ms = total_ms + duration

        if entry.trigger then
            totals[entry.trigger] = totals[entry.trigger] + duration
        end

        local why = entry.reason or ""
        if entry.parent then
            why = why .. " by " .. entry.parent
        end
        table.insert(
            lines,
            row:format(
                entry.status,
                entry.phase,
                entry.target,
                ms(entry.start_ms),
                ms(entry.duration_ms),
                ms(entry.self_ms),
                why
            )
        )
        if entry.err then
            for _, line in ipairs(vim.split(entry.err, "\n", { plain = true })) do
                table.insert(lines, "    " .. line)
            end
        end
    end

    table.insert(lines, "")
    table.insert(lines, string.rep("-", 60))
    table.insert(lines, string.format("Loader self time: %.2fms", total_ms))
    table.insert(lines, string.format("  Eager (now):   %.2fms", totals.now))
    table.insert(lines, string.format("  Deferred:      %.2fms", totals.later))
    table.insert(lines, string.format("  Ensure:        %.2fms", totals.ensure))
    table.insert(lines, string.format("  Event/FT:      %.2fms", totals.event + totals.filetype))

    table.insert(lines, "")
    table.insert(lines, "Elapsed since core.load started")
    table.insert(lines, "  VimEnter: " .. (timings.enter_ms and ms(timings.enter_ms) or "pending"))
    table.insert(lines, "  Initial queue drained: " .. (timings.ready_ms and ms(timings.ready_ms) or "pending"))

    -- Create a scratch buffer
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

    -- Set buffer options
    vim.bo[buf].modifiable = false
    vim.bo[buf].filetype = "loadtrace"
    vim.bo[buf].bufhidden = "wipe"

    -- Open in a vertical split
    vim.cmd("vsplit")
    vim.api.nvim_win_set_buf(0, buf)
end

return M
