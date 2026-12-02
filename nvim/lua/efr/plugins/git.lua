local pack = require("efr.pack")

-- Review kit: gitsigns marks what changed in every file (against the index, or the branch's
-- merge-base with <leader>gm), codediff shows whole changes side by side.

-- gitsigns loads once the first real file is on screen and attaches to it then
vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	group = vim.api.nvim_create_augroup("efr.git", { clear = true }),
	once = true,
	callback = function()
		vim.schedule(function()
			pack.ensure("gitsigns.nvim")
		end)
	end,
})

local function gs(mode, lhs, action, desc)
	pack.key(mode, lhs, "gitsigns.nvim", function()
		action(require("gitsigns"))
	end, { desc = desc })
end

-- in a diff window ]c and [c keep their built-in meaning
gs("n", "]c", function(g)
	if vim.wo.diff then
		vim.cmd.normal({ "]c", bang = true })
	else
		g.nav_hunk("next")
	end
end, "Next hunk")
gs("n", "[c", function(g)
	if vim.wo.diff then
		vim.cmd.normal({ "[c", bang = true })
	else
		g.nav_hunk("prev")
	end
end, "Previous hunk")

gs("n", "<leader>gp", function(g)
	g.preview_hunk()
end, "Preview hunk")
gs("n", "<leader>gr", function(g)
	g.reset_hunk()
end, "Reset hunk")
gs("x", "<leader>gr", function(g)
	g.reset_hunk({ vim.fn.line("v"), vim.fn.line(".") })
end, "Reset the selected lines")
gs("n", "<leader>gh", function(g)
	g.stage_hunk()
end, "Stage or unstage hunk")
gs("n", "<leader>gs", function(g)
	if #(g.get_hunks() or {}) > 0 then
		g.stage_buffer()
	else
		g.reset_buffer_index()
	end
end, "Stage or unstage the file")
gs("n", "<leader>gb", function(g)
	g.blame_line({ full = true })
end, "Blame line")
gs("n", "<leader>gB", function(g)
	g.blame()
end, "Blame file")

-- signs against the index (what is not staged yet) or against the merge-base (all the branch's work)
gs("n", "<leader>gm", function(g)
	if vim.g.efr_git_base then
		g.change_base(nil, true)
		vim.g.efr_git_base = nil
		vim.notify("Signs: changes not staged yet")
		return
	end
	local base = require("efr.util.git").merge_base()
	if not base then
		return vim.notify("No default branch to compare with", vim.log.levels.WARN)
	end
	g.change_base(base.sha, true)
	vim.g.efr_git_base = base.ref
	vim.notify("Signs: everything since " .. base.ref)
end, "Toggle signs between the index and the merge-base")

-- the file (or the selected lines) on the forge
pack.key({ "n", "x" }, "<leader>go", "snacks.nvim", function()
	Snacks.gitbrowse()
end, { desc = "Open in the browser" })

pack.cmd({ "CodeDiff" }, "codediff.nvim")
local function codediff(lhs, args, desc)
	pack.key("n", lhs, "codediff.nvim", function()
		local a = type(args) == "function" and args() or args
		if a then
			vim.cmd("CodeDiff " .. a)
		end
	end, { desc = desc })
end
codediff("<leader>dv", "", "Review the working tree")
codediff("<leader>dm", function()
	local ref = require("efr.util.git").default_branch()
	if not ref then
		vim.notify("No default branch to compare with", vim.log.levels.WARN)
	end
	return ref and ref .. "..."
end, "Review the branch (since the merge-base)")
codediff("<leader>dh", "history %", "History of this file")
codediff("<leader>dH", "history", "History of the repository")

return {
	{
		src = pack.gh("lewis6991/gitsigns.nvim"),
		lazy = true,
		setup = function()
			-- one-cell bars; staged hunks keep the shape and fade (the theme's GitSignsStaged*)
			local signs = {
				add = { text = "▎" },
				change = { text = "▎" },
				delete = { text = "▁" },
				topdelete = { text = "▔" },
				changedelete = { text = "▎" },
				untracked = { text = "┆" },
			}
			require("gitsigns").setup({
				signs = signs,
				signs_staged = signs,
				attach_to_untracked = true,
				-- blame at the end of the cursor line once it rests, in the comment cursive
				current_line_blame = true,
				current_line_blame_opts = { delay = 600, virt_text_pos = "eol" },
				current_line_blame_formatter = "<author>, <author_time:%R> · <summary>",
				preview_config = { border = "rounded" },
			})
		end,
	},
	{
		src = pack.gh("esmuellert/codediff.nvim"),
		lazy = true,
		-- its native diff library and file watcher match the plugin version: fetch them with the
		-- update, not on the first :CodeDiff after it
		build = function()
			vim.cmd("CodeDiff install")
		end,
		setup = function()
			require("codediff").setup({
				-- changed lines only whisper, the changed words carry the colour: the theme's
				-- gitsigns preview and word groups hold those tints, and codediff reads them by
				-- name again on every :colorscheme
				highlights = {
					line_insert = "GitSignsAddPreview",
					line_delete = "GitSignsDeletePreview",
					char_insert = "GitSignsAddInline",
					char_delete = "GitSignsDeleteInline",
				},
				explorer = {
					view_mode = "list",
					auto_open_on_cursor = true,
					line_stats = { enabled = true },
				},
				diff = {
					compact = true,
					compact_context_lines = 6,
				},
			})
		end,
	},
}
