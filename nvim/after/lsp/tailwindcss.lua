-- lspconfig asks for file watching, which on Linux without inotifywait means Neovim walks the whole
-- workspace, node_modules included, on the main loop: 1.8 s frozen opening a file in a monorepo.
-- Without it a changed tailwind config is picked up on the next start (ZR).
---@type vim.lsp.Config
return {
	capabilities = { workspace = { didChangeWatchedFiles = { dynamicRegistration = false } } },
}
