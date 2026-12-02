-- Every plugin, gathered from the group files and installed in one vim.pack.add call.
-- A group file returns its specs and sets up its own keys.
local specs = {}
for _, group in ipairs({
	"picker",
	"harpoon",
	"treesitter",
	"lsp",
	"completion",
	"format",
	"lint",
	"git",
	"oil",
	"cmdline",
	"colors",
}) do
	vim.list_extend(specs, require("efr.plugins." .. group))
end
require("efr.pack").add(specs)
