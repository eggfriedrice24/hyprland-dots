-- the dashboard's "ready in" counts from here (efr/util/dashboard.lua)
vim.g.efr_start = vim.uv.hrtime()

-- byte-compiled module cache: the cheapest startup win there is
vim.loader.enable()

-- before any key is mapped: notes the config's keys for the cheatsheet (<leader>?)
require("efr.util.keys").track()

require("efr.config.options")
require("efr.config.keymaps")
require("efr.config.autocmds")
require("efr.config.diagnostics")
require("efr.config.ui")
require("efr.theme")
require("efr.config.look")
require("efr.plugins")
