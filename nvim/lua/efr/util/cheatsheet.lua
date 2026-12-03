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

-- Ghostty's keys, which Neovim never sees: what `ghostty +list-keybinds` prints (its defaults and
-- ghostty/keybinds, as they stand), read once a session, after Neovim's own keys
local ghostty_mods = { ctrl = "C", shift = "S", alt = "M", super = "D" }
local ghostty_keys = {
	arrow_left = "Left",
	arrow_right = "Right",
	arrow_up = "Up",
	arrow_down = "Down",
	page_up = "PageUp",
	page_down = "PageDown",
	home = "Home",
	["end"] = "End",
	insert = "Insert",
	tab = "Tab",
	enter = "CR",
	escape = "Esc",
	copy = "Copy",
	paste = "Paste",
}
-- action (with its argument, then without) -> what it does
local ghostty_actions = {
	reload_config = "Reload the Ghostty config",
	open_config = "Open the Ghostty config",
	copy_to_clipboard = "Copy",
	paste_from_clipboard = "Paste",
	paste_from_selection = "Paste the selection",
	increase_font_size = "Zoom in (larger font)",
	decrease_font_size = "Zoom out (smaller font)",
	reset_font_size = "Reset the zoom",
	["write_screen_file:copy,plain"] = "Scrollback to a file, copy its path",
	["write_screen_file:paste,plain"] = "Scrollback to a file, paste its path",
	["write_screen_file:open,plain"] = "Scrollback to a file, open it",
	["adjust_selection:left"] = "Extend the selection left",
	["adjust_selection:right"] = "Extend the selection right",
	["adjust_selection:up"] = "Extend the selection up",
	["adjust_selection:down"] = "Extend the selection down",
	scroll_page_up = "Scroll a page up",
	scroll_page_down = "Scroll a page down",
	scroll_to_top = "Scroll to the top",
	scroll_to_bottom = "Scroll to the bottom",
	previous_tab = "Previous tab",
	next_tab = "Next tab",
	last_tab = "Last tab",
	new_tab = "New tab",
	close_tab = "Close the tab",
	["move_tab:-1"] = "Move the tab left",
	["move_tab:1"] = "Move the tab right",
	new_window = "New window",
	close_window = "Close the window",
	quit = "Quit Ghostty",
	["new_split:right"] = "New split to the right",
	["new_split:down"] = "New split below",
	["goto_split:previous"] = "Previous split",
	["goto_split:next"] = "Next split",
	["goto_split:up"] = "Go to the split above",
	["goto_split:down"] = "Go to the split below",
	["goto_split:left"] = "Go to the split on the left",
	["goto_split:right"] = "Go to the split on the right",
	["resize_split:up,10"] = "Move the split edge up",
	["resize_split:down,10"] = "Move the split edge down",
	["resize_split:left,10"] = "Move the split edge left",
	["resize_split:right,10"] = "Move the split edge right",
	toggle_split_zoom = "Zoom the split (fill the window, and back)",
	["jump_to_prompt:-1"] = "Previous shell prompt",
	["jump_to_prompt:1"] = "Next shell prompt",
	start_search = "Search the scrollback",
	end_search = "End the search",
	select_all = "Select all",
	inspector = "Terminal inspector",
	toggle_fullscreen = "Fullscreen",
	toggle_command_palette = "Command palette",
	copy_url_to_clipboard = "Copy the URL under the mouse",
}

---@type table[]?
local ghostty_list

--- ctrl+shift+arrow_left -> <C-S-Left>; key_c and digit_1 (keys by position, kept for the
--- Georgian layout) read as c and 1
local function ghostty_label(trigger)
	local parts = vim.split(trigger, "+", { plain = true })
	-- a trailing + is the key itself (ctrl++)
	if trigger:sub(-1) == "+" then
		parts = vim.split(trigger:sub(1, -3), "+", { plain = true })
		parts[#parts + 1] = "+"
	end
	local key = table.remove(parts)
	key = ghostty_keys[key] or key:gsub("^key_", ""):gsub("^digit_", ""):gsub("^f(%d+)$", "F%1")
	local mods = {}
	for _, mod in ipairs(parts) do
		mods[#mods + 1] = ghostty_mods[mod] or mod
	end
	if #mods == 0 then
		return #key > 1 and "<" .. key .. ">" or key
	end
	return "<" .. table.concat(mods, "-") .. "-" .. key .. ">"
end

local function ghostty()
	if ghostty_list then
		return ghostty_list
	end
	ghostty_list = {}
	if vim.fn.executable("ghostty") == 0 then
		return ghostty_list
	end
	local done = vim.system({ "ghostty", "+list-keybinds" }, { text = true }):wait()
	local seen = {}
	for line in (done.stdout or ""):gmatch("[^\n]+") do
		-- the trigger can hold an = of its own (ctrl+==increase_font_size:1); actions start with a letter
		local trigger, action = line:match("^keybind = (.-)=(%a[%w_]*.*)$")
		if trigger then
			local key = ghostty_label(trigger)
			local name, arg = action:match("^([%w_]+):?(.*)$")
			local tab = name == "goto_tab" and arg
			local desc = ghostty_actions[action]
				or ghostty_actions[name]
				or (tab and "Tab " .. tab)
				or (name:gsub("_", " "):gsub("^%l", string.upper) .. (arg ~= "" and " " .. arg or ""))
			if not seen[key .. "\0" .. desc] then
				seen[key .. "\0" .. desc] = true
				ghostty_list[#ghostty_list + 1] = {
					key = key,
					modes = "",
					desc = desc,
					section = "Ghostty",
					-- what typing matches: Ghostty's own spelling and the action too
					text = table.concat({ key, trigger, desc, action, "Ghostty" }, " "),
				}
			end
		end
	end
	return ghostty_list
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
	-- Ghostty's keys last: Enter only closes the picker on them (run stays nil)
	return vim.list_extend(list, vim.deepcopy(ghostty()))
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
