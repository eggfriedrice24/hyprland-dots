local pack = require("efr.pack")

-- Linters that have no language server (eslint, oxlint, golangci-lint and ruff are servers).
-- nvim-lint loads the first time one of them has a file to lint.
local linters_by_ft = {
	lua = { "selene" },
	markdown = { "markdownlint" },
	-- no zsh: shellcheck only knows sh, bash, dash and ksh
	sh = { "shellcheck" },
	bash = { "shellcheck" },
}

-- without its config selene does not know the vim global and flags every use of it;
-- lua_ls covers the rest
local needs_config = { selene = { "selene.toml" } }

local max_size = 100 * 1024

local function lint(buf)
	if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then
		return
	end
	local names = linters_by_ft[vim.bo[buf].filetype]
	if not names then
		return
	end
	local stat = vim.uv.fs_stat(vim.api.nvim_buf_get_name(buf))
	if stat and stat.size > max_size then
		return
	end
	names = vim.tbl_filter(function(name)
		return not needs_config[name] or vim.fs.root(buf, needs_config[name]) ~= nil
	end, names)
	if #names == 0 or not pack.ensure("nvim-lint") then
		return
	end
	vim.api.nvim_buf_call(buf, function()
		require("lint").try_lint(names)
	end)
end

local group = vim.api.nvim_create_augroup("efr.lint", { clear = true })
vim.api.nvim_create_autocmd("FileType", {
	group = group,
	pattern = vim.tbl_keys(linters_by_ft),
	callback = function(ev)
		-- after the file is drawn
		vim.schedule(function()
			lint(ev.buf)
		end)
	end,
})
vim.api.nvim_create_autocmd({ "BufWritePost", "InsertLeave" }, {
	group = group,
	callback = function(ev)
		lint(ev.buf)
	end,
})

return {
	{
		src = pack.gh("mfussenegger/nvim-lint"),
		lazy = true,
		setup = function()
			-- the buffer arrives on stdin, so --stdin stays; MD013 (line length) is the formatter's job
			require("lint").linters.markdownlint.args = { "--stdin", "--disable", "MD013" }
		end,
	},
}
