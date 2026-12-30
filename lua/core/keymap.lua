-- Keep real mappings native. Only group labels need which-key.
return function(specs, buf)
    local groups = {}
    for _, spec in ipairs(specs) do
        local mode = spec.mode or specs.mode or "n"
        local target_buf = spec.buffer or buf
        if spec[2] then
            vim.keymap.set(mode, spec[1], spec[2], {
                desc = spec.desc,
                buf = target_buf,
                silent = spec.silent ~= false,
                remap = spec.noremap == false,
                expr = spec.expr,
            })
        elseif spec.group then
            table.insert(groups, { spec[1], group = spec.group, mode = mode, buffer = target_buf })
        end
    end
    if #groups > 0 then
        require("which-key").add(groups)
    end
end
