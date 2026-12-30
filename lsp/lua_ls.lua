return {
    cmd = { "lua-language-server" },
    filetypes = { "lua" },
    root_markers = { ".luarc.json", ".luarc.jsonc", ".git" },
    settings = {
        Lua = {
            -- lazydev.nvim handles workspace library (Neovim API stubs)
            completion = { callSnippet = "Replace" },
            format = { enable = false }, -- Disable formatting (formatting is done by stylua via conform)
        },
    },
}
