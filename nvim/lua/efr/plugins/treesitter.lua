local pack = require("efr.pack")

-- the parsers to have (efr/parsers.lua); missing() lists those not built yet
local parsers = require("efr.parsers")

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

-- a parser added to the list builds once the UI is up (a new machine builds them all in stage 9,
-- install/nvim-sync.lua; a headless start leaves it to that)
vim.api.nvim_create_autocmd("VimEnter", {
	group = group,
	once = true,
	callback = function()
		if #vim.api.nvim_list_uis() == 0 then
			return
		end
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
