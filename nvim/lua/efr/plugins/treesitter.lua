local pack = require("efr.pack")

-- parsers for what is actually edited here; nvim-treesitter (main) builds them with the tree-sitter CLI
local parsers = {
	"astro",
	"bash",
	"css",
	"diff",
	"dockerfile",
	"git_rebase",
	"gitcommit",
	"gitignore",
	"go",
	"gomod",
	"gosum",
	"html",
	"hyprlang",
	"javascript",
	"jsdoc",
	"json",
	"lua",
	"luadoc",
	"markdown",
	"markdown_inline",
	"python",
	"query",
	"regex",
	"rust",
	"scss",
	"sql",
	"styled",
	"toml",
	"tsx",
	"typescript",
	"vim",
	"vimdoc",
	"yaml",
	"zig",
}

local function missing()
	local dir = vim.fn.stdpath("data") .. "/site/parser/"
	return vim.tbl_filter(function(lang)
		return not vim.uv.fs_stat(dir .. lang .. ".so")
	end, parsers)
end

local group = vim.api.nvim_create_augroup("efr.treesitter", { clear = true })

-- highlighting and folds for any buffer whose language has a parser; nvim-treesitter itself only
-- loads with the first such buffer (its queries and filetype mappings), never on an empty start
vim.api.nvim_create_autocmd("FileType", {
	group = group,
	callback = function(ev)
		pack.ensure("nvim-treesitter")
		local lang = vim.treesitter.language.get_lang(ev.match)
		if not lang or not pcall(vim.treesitter.start, ev.buf, lang) then
			return
		end
		vim.opt_local.foldmethod = "expr"
		vim.opt_local.foldexpr = "v:lua.vim.treesitter.foldexpr()"
	end,
})

-- a new machine (or a parser added to the list) builds what is missing once the UI is up
vim.api.nvim_create_autocmd("VimEnter", {
	group = group,
	once = true,
	callback = function()
		vim.schedule(function()
			local todo = missing()
			if #todo > 0 and pack.ensure("nvim-treesitter") then
				require("nvim-treesitter").install(todo)
			end
		end)
	end,
})

-- close and rename the paired tag while typing markup
pack.ft({ "html", "javascriptreact", "typescriptreact", "astro", "xml", "mdx" }, "nvim-ts-autotag")

return {
	{
		src = pack.gh("nvim-treesitter/nvim-treesitter"),
		version = "main",
		lazy = true,
		setup = function()
			vim.treesitter.language.register("markdown", "mdx")
		end,
		build = function()
			vim.cmd("TSUpdate")
		end,
	},
	{
		src = pack.gh("windwp/nvim-ts-autotag"),
		lazy = true,
		setup = function()
			require("nvim-ts-autotag").setup()
		end,
	},
	parsers = parsers,
}
