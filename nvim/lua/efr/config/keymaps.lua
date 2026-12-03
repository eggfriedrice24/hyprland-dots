local map = vim.keymap.set

-- the description is what the cheatsheet (<leader>?) shows
local function opts(desc)
	return { silent = true, desc = desc }
end

-- the leader alone does nothing (no cursor step to the right)
map("n", "<Space>", "<Nop>", { silent = true })

-- every key above and in the plugin files, searchable (loads the picker on first use)
require("efr.pack").key("n", "<leader>?", "snacks.nvim", function()
	require("efr.util.cheatsheet").open()
end, opts("All keys"))

-- Esc clears the search highlight and closes the floats that pop up at the cursor, also from
-- inside one: hover and the diagnostic float (marked by vim.lsp.util.open_floating_preview) and
-- gitsigns' hunk preview. A cursor float reports itself as relative "win", hence the marks.
-- Pickers and oil keep their own Esc
map("n", "<Esc>", function()
	vim.cmd.nohlsearch()
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		if vim.w[win].lsp_floating_bufnr or vim.w[win].gitsigns_preview then
			pcall(vim.api.nvim_win_close, win, true)
		end
	end
end, opts("Clear the search highlight, close hover floats"))

-- windows
map("n", "<m-h>", "<C-w>h", opts("Window left"))
map("n", "<m-j>", "<C-w>j", opts("Window below"))
map("n", "<m-k>", "<C-w>k", opts("Window above"))
map("n", "<m-l>", "<C-w>l", opts("Window right"))
map("n", "<m-tab>", "<C-^>", opts("Alternate file"))

-- tabs
map("n", "te", "<cmd>tabedit<cr>", { desc = "New tab" })
map("n", "<Tab>", "<cmd>tabnext<cr>", opts("Next tab"))
map("n", "<S-Tab>", "<cmd>tabprevious<cr>", opts("Previous tab"))

-- motion: line start/end, and j/k over wrapped lines
map({ "n", "o", "x" }, "<s-h>", "^", opts("Line start"))
map({ "n", "o", "x" }, "<s-l>", "g_", opts("Line end"))
map({ "n", "x" }, "j", "gj", opts("Down a screen line"))
map({ "n", "x" }, "k", "gk", opts("Up a screen line"))

-- editing: keep the selection on indent, keep the register when pasting over a selection
map("v", "<", "<gv", opts("Indent left, keep the selection"))
map("v", ">", ">gv", opts("Indent right, keep the selection"))
map("x", "p", [["_dP]], { desc = "Paste over, keep the register" })

map("n", "<leader>w", function()
	vim.wo.wrap = not vim.wo.wrap
end, { desc = "Toggle wrap" })

map("t", "<C-;>", [[<C-\><C-n>]], opts("Leave terminal mode"))

-- reload the whole config in place (0.12's :restart)
map("n", "ZR", "<cmd>restart<cr>", { desc = "Restart Neovim" })

-- where the cursor is, or the selected code, for a review or a prompt
map("n", "<leader>yf", function()
	require("efr.util.copy").position()
end, { desc = "Copy path:line (repository relative)" })
map("n", "<leader>yp", function()
	require("efr.util.copy").position(true)
end, { desc = "Copy path:line (absolute)" })
map("x", "<leader>cc", function()
	require("efr.util.copy").codeblock()
end, { desc = "Copy the selection as a code block" })

-- buffers nobody is looking at
map("n", "<leader>bh", function()
	require("efr.util.buffers").close("hidden")
end, { desc = "Close hidden buffers" })
map("n", "<leader>bu", function()
	require("efr.util.buffers").close("nameless")
end, { desc = "Close nameless buffers" })
