-- The keys this config maps (efr/util/keys.lua) in the picker's narrow card: one row per key, the
-- key in the yolk, what it does, its section dim at the end; typing searches all three, Enter runs
-- the key (normal mode keys outside plugin windows; the others only close it).
local M = {}

-- file under lua/efr/ -> section, in this order; any other file goes under Other
local sections = {
	{ "config/keymaps", "Editor" },
	{ "plugins/picker", "Picker" },
	{ "plugins/oil", "Files" },
	{ "plugins/harpoon", "Harpoon" },
	{ "plugins/lsp", "LSP" },
	{ "plugins/format", "Format" },
	{ "plugins/git", "Git" },
}

-- <leader>bh -> ␣bh, <m-h> -> <M-h>: the keys as Neovim spells them, the leader as one glyph
local function label(lhs)
	local rest = lhs:match("^<[Ll]eader>(.*)$")
	local leader = ""
	if rest then
		leader = (vim.g.mapleader or "\\") == " " and "␣" or vim.fn.keytrans(vim.g.mapleader or "\\")
		lhs = rest
	end
	return leader .. (vim.fn.keytrans(vim.keycode(lhs)):gsub("<lt>", "<"))
end

local function items()
	local rank, name = {}, {}
	for i, s in ipairs(sections) do
		rank[s[1]], name[s[1]] = i, s[2]
	end
	local list = {}
	for i, key in ipairs(require("efr.util.keys").list) do
		local modes = table.concat(key.modes, " ")
		local section = name[key.file] or "Other"
		local item = {
			order = (rank[key.file] or #sections + 1) * 1000 + i,
			key = label(key.lhs),
			modes = modes ~= "n" and modes or "",
			desc = key.desc,
			section = section,
			lhs = key.lhs,
			run = vim.tbl_contains(key.modes, "n") and not key.scoped,
		}
		-- what typing matches: the key both ways (␣gb and leader gb), the description, the section
		item.text = table.concat({ item.key, key.lhs, key.desc, section }, " ")
		list[#list + 1] = item
	end
	table.sort(list, function(a, b)
		return a.order < b.order
	end)
	return list
end

---@param opts? table extra snacks picker options (a starting `pattern`, for one)
function M.open(opts)
	local list = items()
	local keyw = 0
	for _, item in ipairs(list) do
		keyw = math.max(keyw, vim.api.nvim_strwidth(item.key) + (item.modes ~= "" and #item.modes + 1 or 0))
	end
	local align = Snacks.picker.util.align
	Snacks.picker.pick(vim.tbl_extend("force", {
		source = "keys",
		title = "Keys",
		items = list,
		layout = "card",
		format = function(item)
			local ret = { { item.key, "EfrKeysKey" } }
			if item.modes ~= "" then
				ret[#ret + 1] = { " " .. item.modes, "EfrKeysMode" }
			end
			ret[#ret + 1] =
				{ (" "):rep(keyw - vim.api.nvim_strwidth(item.key) - (item.modes ~= "" and #item.modes + 1 or 0) + 2) }
			ret[#ret + 1] = { align(item.desc, 50, { truncate = true }) }
			ret[#ret + 1] = { " " .. item.section, "EfrKeysMode" }
			return ret
		end,
		confirm = function(picker, item)
			picker:close()
			if item and item.run then
				local keys = item.lhs:gsub("^<[Ll]eader>", vim.g.mapleader or "\\")
				vim.schedule(function()
					vim.api.nvim_feedkeys(vim.keycode(keys), "m", false)
				end)
			end
		end,
	}, opts or {}))
end

return M
