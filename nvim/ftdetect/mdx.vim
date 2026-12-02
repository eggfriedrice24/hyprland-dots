" .mdx is unknown to Neovim; an ftdetect line costs nothing, vim.filetype.add() would load
" the whole filetype table at startup
autocmd BufRead,BufNewFile *.mdx setfiletype mdx
