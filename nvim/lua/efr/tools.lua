-- Mason packages: language servers, formatters and linters. A plain list so the installer can
-- read it without loading any plugin (stage 9 installs it headless).
return {
	-- language servers
	"astro-language-server",
	"basedpyright",
	"css-lsp",
	"emmet-language-server",
	"eslint-lsp",
	"gopls",
	"html-lsp",
	"json-lsp",
	"lua-language-server",
	"oxlint",
	"ruff",
	"rust-analyzer",
	"tailwindcss-language-server",
	"vtsls",
	"yaml-language-server",
	"zls",

	-- formatters
	"gofumpt",
	"goimports",
	"oxfmt",
	"prettierd",
	"shfmt",
	"stylua",

	-- linters
	"golangci-lint",
	"golangci-lint-langserver",
	"markdownlint",
	"selene",
	"shellcheck",
}
