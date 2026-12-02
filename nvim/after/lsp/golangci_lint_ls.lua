-- golangci-lint through its language server (async), not nvim-lint, whose linter runs
-- `golangci-lint version` and `go env GOMOD` synchronously when it loads. lspconfig's
-- before_init checks the version synchronously too, only to switch to v1 flags: Mason installs
-- v2, which lspconfig's default command already targets.
---@type vim.lsp.Config
return {
	before_init = function() end,
}
