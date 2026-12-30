describe("Review mode", function()
    it("starts with no language servers, background Git scans or session writes", function()
        local result = vim.system({
            vim.v.progpath,
            "--headless",
            "--noplugin",
            "-n",
            "-i",
            "NONE",
            "-u",
            "tests/init.lua",
            "-c",
            'lua local ok, err = pcall(dofile, "tests/review.lua"); if not ok then print(err); vim.cmd.cquit() end',
            "-c",
            "qa!",
        }, { env = { NVIM_MODE = "review" }, text = true }):wait(5000)
        assert.are.equal(0, result.code, result.stderr)
    end)
end)
