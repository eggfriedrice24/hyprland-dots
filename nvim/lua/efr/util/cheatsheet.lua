-- The keys this config maps (efr/util/keys.lua), in a float drawn like the picker: rounded border,
-- the title as the one yolk chip, key hints on the bottom border. Sections follow the file that
-- maps the keys, laid out in as many columns as the screen holds; it scrolls when they do not fit.
local M = {}

-- file under lua/efr/ -> section, in this order; any other file goes under Other
local sections = {
	{ "config/keymaps", "Editor" },
	{ "plugins/picker", "Picker" },
	{ "plugins/oil", "Files" },
	{ "plugins/harpoon", "Harpoon" },
	{ "plugins/lsp", "LSP" },
	{ "plugins/format", "Format" },
	{ "plugins/git", "Git and review" },
}

local gap = 4
local max_desc = 44
local win

local function width(s)
	return vim.api.nvim_strwidth(s)
end

local function truncate(s, w)
	if width(s) <= w then
		return s
	end
	return vim.fn.strcharpart(s, 0, w - 1) .. "…"
end

-- <leader>bh -> ␣bh, <m-h> -> <M-h>: the keys as Neovim spells them, the leader as one glyph
local function label(lhs)
	local rest = lhs:match("^<[Ll]eader>(.*)$")
	if not rest then
		return (vim.fn.keytrans(vim.keycode(lhs)):gsub("<lt>", "<"))
	end
	local leader = vim.g.mapleader or "\\"
	return (leader == " " and "␣" or vim.fn.keytrans(leader)) .. vim.fn.keytrans(vim.keycode(rest))
end

-- the sections as { title, rows }, rows as { key, modes, desc }
local function collect()
	local by_file, order = {}, {}
	for i, s in ipairs(sections) do
		order[s[1]] = i
	end
	for _, key in ipairs(require("efr.util.keys").list) do
		local file = order[key.file] and key.file or "other"
		by_file[file] = by_file[file] or {}
		local modes = table.concat(key.modes, " ")
		table.insert(by_file[file], { label(key.lhs), modes ~= "n" and modes or "", key.desc })
	end
	local out = {}
	for _, s in ipairs(sections) do
		if by_file[s[1]] then
			out[#out + 1] = { s[2], by_file[s[1]] }
		end
	end
	if by_file.other then
		out[#out + 1] = { "Other", by_file.other }
	end
	return out
end

local function render()
	local groups = collect()
	-- one column width for all: the widest key with its modes, the widest description (capped)
	local keyw, descw = 0, 0
	for _, g in ipairs(groups) do
		for _, row in ipairs(g[2]) do
			keyw = math.max(keyw, width(row[1]) + (row[2] ~= "" and width(row[2]) + 1 or 0))
			descw = math.max(descw, width(row[3]))
		end
	end
	descw = math.min(descw, max_desc)
	local colw = keyw + 2 + descw

	-- columns: as many as fit, filled top down to about the same height
	local total = 0
	for _, g in ipairs(groups) do
		total = total + #g[2] + 2
	end
	local fit = math.max(1, math.floor((vim.o.columns - 6 + gap) / (colw + gap)))
	local target = math.ceil(total / math.min(fit, #groups))
	local cols, used = { {} }, 0
	for _, g in ipairs(groups) do
		local col = cols[#cols]
		if #col > 0 and used + #g[2] + 1 > target and #cols < fit then
			col = {}
			cols[#cols + 1] = col
			used = 0
		end
		if #col > 0 then
			col[#col + 1] = false -- a blank line between sections
		end
		col[#col + 1] = { head = g[1] }
		for _, row in ipairs(g[2]) do
			col[#col + 1] = row
		end
		used = #col
	end

	local height = 0
	for _, col in ipairs(cols) do
		height = math.max(height, #col)
	end
	local lines, marks = {}, {}
	for i = 1, height do
		-- one space of margin inside the border
		local parts, byte = { " " }, 1
		for c, col in ipairs(cols) do
			local cell, pad = col[i], colw
			local text
			if cell and cell.head then
				text = cell.head
				marks[#marks + 1] = { i - 1, byte, byte + #text, "EfrKeysHead" }
			elseif cell then
				local key, modes, desc = cell[1], cell[2], truncate(cell[3], descw)
				marks[#marks + 1] = { i - 1, byte, byte + #key, "EfrKeysKey" }
				text = key
				if modes ~= "" then
					marks[#marks + 1] = { i - 1, byte + #key + 1, byte + #key + 1 + #modes, "EfrKeysMode" }
					text = text .. " " .. modes
				end
				text = text .. (" "):rep(keyw - width(text) + 2)
				marks[#marks + 1] = { i - 1, byte + #text, byte + #text + #desc, "EfrKeysDesc" }
				text = text .. desc
			else
				text = ""
			end
			if c < #cols then
				text = text .. (" "):rep(pad - width(text) + gap)
			end
			parts[#parts + 1] = text
			byte = byte + #text
		end
		lines[i] = table.concat(parts)
	end
	return lines, marks, #cols * colw + (#cols - 1) * gap + 2
end

function M.close()
	if win and vim.api.nvim_win_is_valid(win) then
		vim.api.nvim_win_close(win, true)
	end
	win = nil
end

function M.toggle()
	if win and vim.api.nvim_win_is_valid(win) then
		return M.close()
	end
	local lines, marks, w = render()
	local buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	local ns = vim.api.nvim_create_namespace("efr.cheatsheet")
	for _, m in ipairs(marks) do
		vim.api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] })
	end
	vim.bo[buf].modifiable = false
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].filetype = "efrkeys"

	w = math.min(w, vim.o.columns - 4)
	local h = math.min(#lines, vim.o.lines - vim.o.cmdheight - 6)
	win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		width = w,
		height = h,
		row = math.floor((vim.o.lines - h) / 2) - 1,
		col = math.floor((vim.o.columns - w) / 2),
		style = "minimal",
		border = "rounded",
		title = { { " Keys ", "SnacksTitle" } },
		title_pos = "left",
		footer = {
			{ " q ", "SnacksFooterKey" },
			{ "close ", "SnacksFooterDesc" },
			{ #lines > h and " j k " or "", "SnacksFooterKey" },
			{ #lines > h and "scroll " or "", "SnacksFooterDesc" },
		},
		footer_pos = "right",
	})
	vim.wo[win].winhighlight = "NormalFloat:SnacksPicker,FloatBorder:SnacksPickerBorder"
	vim.wo[win].cursorline = false
	vim.wo[win].wrap = false
	for _, lhs in ipairs({ "q", "<Esc>" }) do
		vim.keymap.set("n", lhs, M.close, { buffer = buf, nowait = true })
	end
	vim.api.nvim_create_autocmd("WinLeave", { buffer = buf, once = true, callback = M.close })
end

return M
