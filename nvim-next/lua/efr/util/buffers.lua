-- Buffer cleanup, as close-buffers.nvim did it: never a buffer with unsaved edits or one on screen.
local M = {}

---@param kind "hidden"|"nameless"
function M.close(kind)
	local shown = {}
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		shown[vim.api.nvim_win_get_buf(win)] = true
	end
	local closed = 0
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		local candidate = vim.bo[buf].buflisted and not vim.bo[buf].modified and not shown[buf]
		if candidate and (kind == "hidden" or vim.api.nvim_buf_get_name(buf) == "") then
			if pcall(vim.api.nvim_buf_delete, buf, {}) then
				closed = closed + 1
			end
		end
	end
	vim.notify(("Closed %d %s buffer%s"):format(closed, kind, closed == 1 and "" or "s"))
end

return M
