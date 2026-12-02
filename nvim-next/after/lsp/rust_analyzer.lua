-- clippy on save; a loose .rs file outside any Cargo workspace still gets diagnostics, rooted at
-- its directory with the .rs files there loaded as detached files
local base = dofile(vim.api.nvim_get_runtime_file("lsp/rust_analyzer.lua", false)[1])
local markers = { "Cargo.toml", "rust-project.json" }

---@type vim.lsp.Config
return {
	root_dir = function(bufnr, on_dir)
		local file = vim.api.nvim_buf_get_name(bufnr)
		if vim.fs.root(file, markers) then
			return base.root_dir(bufnr, on_dir)
		end
		on_dir(vim.fs.dirname(file))
	end,
	before_init = function(params, config)
		base.before_init(params, config)
		if not vim.fs.root(config.root_dir, markers) then
			params.initializationOptions = vim.tbl_extend("force", params.initializationOptions or {}, {
				detachedFiles = vim.fn.glob(config.root_dir .. "/*.rs", true, true),
			})
		end
	end,
	settings = {
		["rust-analyzer"] = { check = { command = "clippy" } },
	},
}
