local opt = vim.opt

-- leader first: every mapping made after this line sees it
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- built-in plugins and providers nothing here uses (oil replaces netrw; gx is built in, not netrw),
-- matchit stays for % on html tags
for _, name in ipairs({
	"loaded_netrw",
	"loaded_netrwPlugin",
	"loaded_gzip",
	"loaded_tarPlugin",
	"loaded_zipPlugin",
	"loaded_tutor_mode_plugin",
	"loaded_remote_plugins",
	"loaded_spellfile_plugin",
}) do
	vim.g[name] = 1
end
for _, provider in ipairs({ "python3", "node", "perl", "ruby" }) do
	vim.g["loaded_" .. provider .. "_provider"] = 0
end

-- editing
opt.clipboard = "unnamedplus"
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.undofile = true
-- ZR (:restart) reads the files named on the command line, then its session reads them again
-- (neovim#34204). A reload saved for undo skips the undo file, which would leave one bogus step
-- in place of the history; reload plainly until the session is in
if vim.v.startreason == "restart" then
	local undoreload = opt.undoreload:get()
	opt.undoreload = 0
	vim.api.nvim_create_autocmd("SessionLoadPost", {
		once = true,
		callback = function()
			opt.undoreload = undoreload
		end,
	})
end
opt.swapfile = false
opt.updatetime = 100
opt.iskeyword:append("-")
opt.whichwrap:append("<,>,[,],h,l")
opt.formatoptions:append("r")
opt.mouse = ""

-- search
opt.ignorecase = true
opt.smartcase = true

-- view
opt.number = true
opt.relativenumber = true
opt.cursorline = true
opt.signcolumn = "yes"
opt.wrap = false
opt.scrolloff = 10
opt.sidescrolloff = 8
opt.termguicolors = true
opt.title = true
opt.showmode = false
opt.laststatus = 3
opt.cmdheight = 0
opt.winborder = "rounded"
opt.pumheight = 10
opt.shortmess:append("c")
opt.fillchars:append({ stl = " ", diff = "╱", eob = " ", fold = " " })

-- folds (treesitter sets the method per buffer): everything starts open, a closed fold shows its
-- first line with its own highlighting instead of "+-- N lines"
opt.foldlevel = 99
opt.foldlevelstart = 99
opt.foldtext = ""

-- windows
opt.splitbelow = true
opt.splitright = true
opt.splitkeep = "cursor"
