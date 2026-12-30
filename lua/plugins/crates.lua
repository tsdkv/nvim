local M = {}

function M.setup()
    local crates = require("crates")
    crates.setup({
        lsp = {
            enabled = true,
            actions = true,
            completion = true,
            hover = true,
        },
        on_attach = function(buf)
            require("core.keymap")({
                { "<leader>rc", group = "Crates" },
                { "<leader>rcu", crates.upgrade_crate, desc = "Upgrade Crate" },
                { "<leader>rcU", crates.upgrade_all_crates, desc = "Upgrade All Crates" },
                { "<leader>rci", crates.show_crate_popup, desc = "Crate Info" },
                { "<leader>rcf", crates.show_features_popup, desc = "Crate Features" },
                { "<leader>rcd", crates.show_dependencies_popup, desc = "Crate Dependencies" },
                { "<leader>rcv", crates.show_versions_popup, desc = "Crate Versions" },
            }, buf)
        end,
    })
end

return M
