local pack = require("efr.pack")

local function list()
	return require("harpoon"):list()
end

pack.key("n", "<leader>a", "harpoon", function()
	list():add()
end, { desc = "Harpoon: mark file" })

pack.key("n", "<leader>p", "harpoon", function()
	local harpoon = require("harpoon")
	harpoon.ui:toggle_quick_menu(harpoon:list())
end, { desc = "Harpoon: quick menu" })

return {
	{ src = pack.gh("nvim-lua/plenary.nvim"), lazy = true },
	{
		src = pack.gh("ThePrimeagen/harpoon"),
		version = "harpoon2",
		lazy = true,
		deps = { "plenary.nvim" },
		setup = function()
			require("harpoon"):setup()
		end,
	},
}
