local pack = require("efr.pack")

-- A formatter runs on save only where it is asked for:
--   web files: the project's oxfmt config, else its prettier config (through prettierd), else
--   nothing inside a project; a loose file (no package.json and no .git above) gets oxfmt's
--   defaults. Rust, Go, Zig, Lua, shell and Python always get their standard formatter.
-- <leader>f formats on request, falling back to oxfmt's defaults where nothing is configured.

local web = {
	"css",
	"graphql",
	"html",
	"javascript",
	"javascriptreact",
	"json",
	"jsonc",
	"less",
	"markdown",
	"mdx",
	"scss",
	"toml",
	"typescript",
	"typescriptreact",
	"yaml",
}

local formatters_by_ft = {
	go = { "goimports", "gofumpt" },
	lua = { "stylua" },
	python = { "ruff_organize_imports", "ruff_format" },
	rust = { "rustfmt" },
	zig = { "zigfmt" },
	-- shfmt without -i takes the indent from .editorconfig
	sh = { "shfmt" },
	bash = { "shfmt" },
	zsh = { "shfmt" },
}
for _, ft in ipairs(web) do
	formatters_by_ft[ft] = { "oxfmt", "prettierd", "oxfmt_loose", stop_after_first = true, lsp_format = "never" }
end
-- prettier has no TOML parser
formatters_by_ft.toml = { "oxfmt", "oxfmt_loose", stop_after_first = true, lsp_format = "never" }

local function format(bufnr)
	local conform = require("conform")
	if not conform.format({ bufnr = bufnr, async = true }) and vim.tbl_contains(web, vim.bo[bufnr].filetype) then
		conform.format({ bufnr = bufnr, async = true, formatters = { "oxfmt_any" } })
	end
end

pack.on({ "BufWritePre" }, "conform.nvim")
pack.cmd({ "ConformInfo" }, "conform.nvim")
pack.key({ "n", "x" }, "<leader>f", "conform.nvim", function()
	format(vim.api.nvim_get_current_buf())
end, { desc = "Format" })

-- gq formats through conform, loading it on first use
vim.o.formatexpr = "v:lua.require'efr.plugins.format'.formatexpr()"

vim.api.nvim_create_user_command("FormatToggle", function(args)
	local scope = args.bang and vim.g or vim.b
	scope.disable_autoformat = not scope.disable_autoformat
	vim.notify(
		("Format on save %s %s"):format(
			scope.disable_autoformat and "off" or "on",
			args.bang and "everywhere" or "for this buffer"
		)
	)
end, { bang = true, desc = "Toggle format on save (! for every buffer)" })

-- oxfmt with its defaults, run from the file's directory
local function oxfmt_defaults(condition)
	local def = vim.deepcopy(require("conform.formatters.oxfmt"))
	def.cwd = function(_, ctx)
		return ctx.dirname
	end
	def.condition = condition
	return def
end

local M = {
	{
		src = pack.gh("stevearc/conform.nvim"),
		lazy = true,
		setup = function()
			require("conform").setup({
				formatters_by_ft = formatters_by_ft,
				default_format_opts = { lsp_format = "fallback" },
				-- a project without a formatter config is the normal case, not a warning
				notify_no_formatters = false,
				format_on_save = function(bufnr)
					if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
						return
					end
					return { timeout_ms = 3000 }
				end,
				formatters = {
					-- only with the project's config; the project's binary, else Mason's. conform also
					-- counts vite.config.* (Vite+ keeps fmt settings there), which would take every Vite
					-- project away from its prettier config
					oxfmt = {
						require_cwd = true,
						cwd = require("conform.util").root_file({
							".oxfmtrc.json",
							".oxfmtrc.jsonc",
							"oxfmt.config.ts",
						}),
					},
					prettierd = {
						require_cwd = true,
						-- a project that has not installed prettier yet is not formatted with the
						-- copy prettierd bundles
						env = { PRETTIERD_LOCAL_PRETTIER_ONLY = "1" },
					},
					oxfmt_loose = oxfmt_defaults(function(_, ctx)
						return vim.fs.root(ctx.dirname, { "package.json", ".git" }) == nil
					end),
					oxfmt_any = oxfmt_defaults(),
				},
			})
		end,
	},
}

function M.formatexpr()
	if pack.ensure("conform.nvim") then
		return require("conform").formatexpr()
	end
	return 1
end

return M
