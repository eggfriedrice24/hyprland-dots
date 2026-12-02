-- eslint only where the project has a config (lspconfig's root_dir); diagnostics on save, and
-- every fixable problem fixed on save, as before
---@type vim.lsp.Config
return {
	settings = { run = "onSave" },
	on_attach = function(client, bufnr)
		-- run = onSave lints nothing until the first save, which then waits seconds for eslint to
		-- load the project's config and rules; a save notice at attach loads them in the background
		-- (and shows the file's problems on open)
		client:notify("textDocument/didSave", { textDocument = { uri = vim.uri_from_bufnr(bufnr) } })
		vim.api.nvim_create_autocmd("BufWritePre", {
			buffer = bufnr,
			group = vim.api.nvim_create_augroup("efr.eslint." .. bufnr, { clear = true }),
			callback = function()
				client:request_sync("workspace/executeCommand", {
					command = "eslint.applyAllFixes",
					arguments = { { uri = vim.uri_from_bufnr(bufnr), version = vim.lsp.util.buf_versions[bufnr] } },
				}, 5000, bufnr)
			end,
		})
	end,
}
