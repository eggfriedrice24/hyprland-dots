local map = vim.keymap.set
local silent = { silent = true }

-- the leader alone does nothing (no cursor step to the right)
map("n", "<Space>", "<Nop>", silent)

-- windows
map("n", "<m-h>", "<C-w>h", silent)
map("n", "<m-j>", "<C-w>j", silent)
map("n", "<m-k>", "<C-w>k", silent)
map("n", "<m-l>", "<C-w>l", silent)
map("n", "<m-tab>", "<C-^>", silent)

-- tabs
map("n", "te", "<cmd>tabedit<cr>")
map("n", "<Tab>", "<cmd>tabnext<cr>", silent)
map("n", "<S-Tab>", "<cmd>tabprevious<cr>", silent)

-- motion: line start/end, and j/k over wrapped lines
map({ "n", "o", "x" }, "<s-h>", "^", silent)
map({ "n", "o", "x" }, "<s-l>", "g_", silent)
map({ "n", "x" }, "j", "gj", silent)
map({ "n", "x" }, "k", "gk", silent)

-- editing: keep the selection on indent, keep the register when pasting over a selection
map("v", "<", "<gv", silent)
map("v", ">", ">gv", silent)
map("x", "p", [["_dP]])

map("n", "<leader>w", function()
	vim.wo.wrap = not vim.wo.wrap
end, { desc = "Toggle wrap" })

map("t", "<C-;>", [[<C-\><C-n>]], silent)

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
