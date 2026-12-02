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
