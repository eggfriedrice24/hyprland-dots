local pack = require("efr.pack")

-- The : line as a box near the top, on ui2's own cmdline window; / and ? stay at the bottom. Pending
-- keys and macro recording move to the statusline (efr/config/look.lua).
pack.on({ "UIEnter" }, "tiny-cmdline.nvim")

return {
	{
		src = pack.gh("rachartier/tiny-cmdline.nvim"),
		lazy = true,
		setup = function()
			local cmdline = require("tiny-cmdline")
			cmdline.setup({
				position = { y = "20%" },
				-- blink's menu follows the box, once blink has loaded
				on_reposition = function()
					if package.loaded["blink.cmp"] then
						cmdline.adapters.blink()
					end
				end,
			})
		end,
	},
}
