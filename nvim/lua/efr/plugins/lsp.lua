local pack = require("efr.pack")

-- Mason's tools (nvim.old reaches the same dir through a link: one download, not two).
-- Their bin/ goes on PATH here, so mason.nvim itself only loads for :Mason or to install.
local mason_root = vim.fn.stdpath("data") .. "/mason"
vim.env.MASON = mason_root
vim.env.PATH = mason_root .. "/bin:" .. vim.env.PATH

local servers = {
	"astro",
	"basedpyright",
	"cssls",
	"emmet_language_server",
	"eslint",
	"golangci_lint_ls",
	"gopls",
	"html",
	"jsonls",
	"lua_ls",
	"oxlint",
	"ruff",
	"rust_analyzer",
	"tailwindcss",
	"tsc",
	"vtsls",
	"yamlls",
	"zls",
}

-- blink.cmp's additions to the default client capabilities, declared up front so servers that
-- start before the first insert (blink loads on InsertEnter) still advertise them; fileOperations
-- lets oil ask servers to update imports when a file is renamed
local capabilities = {
	textDocument = {
		completion = {
			completionItem = {
				resolveSupport = {
					properties = { "documentation", "detail", "additionalTextEdits", "command", "data" },
				},
				insertTextModeSupport = { valueSet = { 1 } },
			},
			insertTextMode = 1,
			completionList = {
				itemDefaults = { "commitCharacters", "editRange", "insertTextFormat", "insertTextMode", "data" },
			},
		},
	},
	workspace = { fileOperations = { didRename = true, willRename = true } },
}

local group = vim.api.nvim_create_augroup("efr.lsp", { clear = true })

-- servers are enabled with the first real file, so an empty start never loads vim.lsp, and one tick
-- later, so that file is on screen first: enable() resolves every config, then attaches the buffers
-- already open (servers take far longer than a tick to initialize anyway)
vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile" }, {
	group = group,
	once = true,
	callback = function()
		vim.schedule(function()
			if not pack.ensure("nvim-lspconfig") then
				return
			end
			vim.lsp.config("*", { capabilities = capabilities })
			vim.lsp.enable(servers)
			-- enable() attaches open buffers itself only once startup has finished
			if vim.v.vim_did_enter == 0 then
				vim.cmd.doautoall("nvim.lsp.enable FileType")
			end
		end)
	end,
})

-- tools missing from Mason (a new machine, or one added to efr/tools.lua) install once the UI is up;
-- a headless run (installer stage 9) installs them with MasonToolsInstallSync instead
vim.api.nvim_create_autocmd("VimEnter", {
	group = group,
	once = true,
	callback = function()
		if #vim.api.nvim_list_uis() == 0 then
			return
		end
		vim.schedule(function()
			local missing = vim.tbl_filter(function(name)
				return not vim.uv.fs_stat(mason_root .. "/packages/" .. name)
			end, require("efr.tools"))
			if #missing > 0 and pack.ensure("mason-tool-installer.nvim") then
				vim.cmd("MasonToolsInstall")
			end
		end)
	end,
})

local function picker(source, opts)
	return function()
		if pack.ensure("snacks.nvim") then
			Snacks.picker[source](opts)
		end
	end
end

-- after a jump, show the diagnostic under the cursor
local function float_on_jump(_, bufnr)
	vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
end

-- keys for buffers with a server, set on LspAttach (vim.lsp.buf behind functions: naming it here
-- would load vim.lsp at startup)
local lsp_keys = {
	{ "n", "gd", picker("lsp_definitions"), "Goto definition" },
	{
		"n",
		"gD",
		function()
			vim.lsp.buf.declaration()
		end,
		"Goto declaration",
	},
	{ "n", "gi", picker("lsp_implementations"), "Goto implementation" },
	{ "n", "gt", picker("lsp_type_definitions"), "Goto type definition" },
	-- nowait: the built-in grn, gra, grr... would make gr wait for a second key
	{ "n", "gr", picker("lsp_references"), "References", { nowait = true } },
	{ "n", ";c", picker("lsp_incoming_calls"), "Incoming calls" },
	{
		"n",
		"K",
		function()
			vim.lsp.buf.hover()
		end,
		"Hover",
	},
	{
		{ "n", "v" },
		"<leader>ca",
		function()
			vim.lsp.buf.code_action()
		end,
		"Code actions",
	},
	{
		"n",
		"<leader>rn",
		function()
			vim.lsp.buf.rename()
		end,
		"Rename symbol",
	},
	{ "n", "gl", vim.diagnostic.open_float, "Line diagnostics" },
	{
		"n",
		"]d",
		function()
			vim.diagnostic.jump({ count = 1, on_jump = float_on_jump })
		end,
		"Next diagnostic",
	},
	{
		"n",
		"[d",
		function()
			vim.diagnostic.jump({ count = -1, on_jump = float_on_jump })
		end,
		"Previous diagnostic",
	},
	{ "n", "<leader>q", vim.diagnostic.setloclist, "Diagnostics to the location list" },
	{ "n", "<leader>dw", picker("diagnostics"), "Workspace diagnostics" },
	{ "n", "<leader>bd", picker("diagnostics_buffer"), "Buffer diagnostics" },
}

-- in the cheatsheet before any server attaches
for _, key in ipairs(lsp_keys) do
	require("efr.util.keys").note(key[1], key[2], key[4], "plugins/lsp")
end

vim.api.nvim_create_autocmd("LspAttach", {
	group = group,
	callback = function(ev)
		for _, key in ipairs(lsp_keys) do
			local opts = vim.tbl_extend("force", { buffer = ev.buf, silent = true, desc = key[4] }, key[5] or {})
			vim.keymap.set(key[1], key[2], key[3], opts)
		end
	end,
})

pack.cmd({ "Mason", "MasonInstall", "MasonUninstall", "MasonLog" }, "mason.nvim")
pack.cmd(
	{ "MasonToolsInstall", "MasonToolsInstallSync", "MasonToolsUpdate", "MasonToolsClean" },
	"mason-tool-installer.nvim"
)

return {
	{ src = pack.gh("neovim/nvim-lspconfig"), lazy = true },
	{
		src = pack.gh("mason-org/mason.nvim"),
		lazy = true,
		setup = function()
			-- PATH is already set above
			require("mason").setup({ install_root_dir = mason_root, PATH = "skip" })
		end,
	},
	{
		src = pack.gh("WhoIsSethDaniel/mason-tool-installer.nvim"),
		lazy = true,
		deps = { "mason.nvim" },
		setup = function()
			require("mason-tool-installer").setup({
				ensure_installed = require("efr.tools"),
				auto_update = false,
				run_on_start = false,
			})
		end,
	},
}
