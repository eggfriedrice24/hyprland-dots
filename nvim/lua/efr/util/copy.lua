-- Copy where the cursor is, or the selected code, in a form to paste into a review or a prompt.
local M = {}

local function path(absolute)
	local name = vim.api.nvim_buf_get_name(0)
	if name == "" then
		return nil
	end
	if absolute then
		return name
	end
	local root = vim.fs.root(0, ".git") or vim.fn.getcwd()
	return vim.fs.relpath(root, name) or vim.fn.fnamemodify(name, ":~")
end

local function copy(text, what)
	vim.fn.setreg("+", text)
	vim.notify("Copied " .. what)
end

--- path:line, relative to the repository (or absolute)
---@param absolute? boolean
function M.position(absolute)
	local p = path(absolute)
	if not p then
		return vim.notify("No file", vim.log.levels.WARN)
	end
	local text = ("%s:%d"):format(p, vim.fn.line("."))
	copy(text, text)
end

--- The selected lines as a fenced code block under their path:lines
function M.codeblock()
	local first, last = vim.fn.line("v"), vim.fn.line(".")
	if first > last then
		first, last = last, first
	end
	local lines = vim.api.nvim_buf_get_lines(0, first - 1, last, false)
	local lang = vim.treesitter.language.get_lang(vim.bo.filetype) or vim.bo.filetype
	local range = first == last and tostring(first) or ("%d-%d"):format(first, last)
	local text = ("%s:%s\n```%s\n%s\n```\n"):format(path() or "[No Name]", range, lang, table.concat(lines, "\n"))
	vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "n", false)
	copy(text, ("%d lines as a code block"):format(#lines))
end

return M
