-- ui2: messages in a small corner window, long output in a pager, no hit-enter prompts.
-- vim._core.ui2 is a private module (renamed once already), so a Neovim upgrade that moves
-- it falls back to the classic message area instead of breaking startup.
local ok, ui2 = pcall(require, "vim._core.ui2")
if not ok then
	vim.o.cmdheight = 1
	return
end

-- how long a message stays: 'messagesopt' takes it since 0.13, whose ui2 refuses the old key;
-- 0.12 knows no timeout item there and still reads msg.msg.timeout
local timeout = 4000
local in_mopt = pcall(function()
	vim.opt.messagesopt:append("timeout:" .. timeout)
end)

ui2.enable({
	msg = {
		target = "msg",
		targets = {
			confirm = "cmd",
			search_cmd = "cmd",
			search_count = "cmd",
			typed_cmd = "cmd",
			wildlist = "cmd",
			completion = "cmd",
			list_cmd = "pager",
			lua_error = "pager",
			rpc_error = "pager",
			shell_out = "pager",
			shell_err = "pager",
			verbose = "pager",
			progress = "pager",
		},
		msg = { height = 0.3, timeout = not in_mopt and timeout or nil },
		pager = { height = 0.5 },
	},
})
