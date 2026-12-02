---@type vim.lsp.Config
return {
	-- Neovim's own API for any workspace that does not describe itself: without it every vim.* is
	-- untyped. A workspace with a .luarc.json (hypr/, which declares Hyprland's API) keeps its own.
	on_init = function(client)
		local root = client.workspace_folders and client.workspace_folders[1] and client.workspace_folders[1].name
		if root and (vim.uv.fs_stat(root .. "/.luarc.json") or vim.uv.fs_stat(root .. "/.luarc.jsonc")) then
			return
		end
		client.config.settings.Lua = vim.tbl_deep_extend("force", client.config.settings.Lua, {
			runtime = { version = "LuaJIT", path = { "lua/?.lua", "lua/?/init.lua" } },
			workspace = { library = { vim.env.VIMRUNTIME, "${3rd}/luv/library" } },
		})
	end,
	settings = {
		Lua = {
			workspace = { checkThirdParty = false },
			completion = { workspaceWord = true, callSnippet = "Both" },
			doc = { privateName = { "^_" } },
			type = { castNumberToInteger = true },
			diagnostics = {
				-- no-unknown flags every value of a plugin that loads lazily: their types are not in the library
				disable = { "incomplete-signature-doc", "trailing-space", "no-unknown" },
				-- vim, and the globals of plugins that load lazily (outside the library)
				globals = { "vim", "Snacks", "MiniIcons" },
				groupSeverity = { strong = "Warning", strict = "Warning" },
				groupFileStatus = {
					ambiguity = "Opened",
					await = "Opened",
					codestyle = "None",
					duplicate = "Opened",
					global = "Opened",
					luadoc = "Opened",
					redefined = "Opened",
					strict = "Opened",
					strong = "Opened",
					["type-check"] = "Opened",
					unbalanced = "Opened",
					unused = "Opened",
				},
				unusedLocalExclude = { "_*" },
			},
			-- stylua formats Lua
			format = { enable = false },
		},
	},
}
