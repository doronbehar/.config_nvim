" {{{1 Uncategorized
" Make any buffer able to be hidden even if not saved
set hidden
" no word wrap:
set nowrap
" Easier to launch new splits:
set splitbelow
set splitright
" When opening new files, look recursively into subdirectories
set path+=**
" The langugages I speak
set spelllang=en,he
filetype plugin on
" Default tex flavor
let g:tex_flavor = 'latex'
" file completion
set isfname-==
set completeopt=menu,menuone,noselect

" {{{1 keys timeout
set timeoutlen=1000
" make the return to normal mode with escape not take too long and confuse me:
set ttimeoutlen=0

" {{{1 search
" highlight search during typing
set nohlsearch
" incremental search
set incsearch
" incremental substitution
if exists('&inccommand')
	set inccommand=split
end
" Smart case: case-sensitive when uppercase, otherwise - not.
set ignorecase
set smartcase

" {{{1 UI
" Colors
set autoread
syntax enable
hi normal guibg=#000000 ctermbg=0
" who uses Ex mode?
map Q <nop>
" Always display the tabline, even if there is only one tab:
set showtabline=2
set list
set showbreak=ˆ
set listchars=tab:›\ ,trail:-,extends:»,precedes:«,eol:¬
" Always display the statusline in all windows:
set laststatus=2
" Hide the default mode text (e.g. -- INSERT -- below the statusline):
set noshowmode
" enable mouse actions
set mouse=a
" folds
function! s:largeFiles()
	setlocal foldmethod=indent
	setlocal foldexpr=0
	let b:nix_disable_fenced_highlight = 1
	let b:lexima_disabled = 1
endfunction
autocmd BufReadPre * if getfsize(expand("<afile>")) > 1024 * 1024 |
	\ call s:largeFiles() |
\ endif
set foldenable
" indentation rules, read more at :help indent.txt
let g:vim_indent_cont = &shiftwidth
set foldcolumn=2
" set lazyredraw only on ssh
if $SSH_CLIENT !=# ''
	set lazyredraw
endif

" {{{1 UX
" From some reason this is not the default on Vim, see
" https://vi.stackexchange.com/a/2163/6411
set backspace=indent,eol,start

" {{{1 tab's and indentation preferences:
set shiftwidth=4
set tabstop=4
set autoindent
set smartindent
set preserveindent
filetype indent on

" {{{1 backup and restore
" https://www.reddit.com/r/neovim/comments/1e5d7zw/windows_backupdir_related_settings_best_practices/
set shellslash
set backupdir=~/.local/share/nvim/tmp//
set directory=~/.local/share/nvim/tmp//
set viewdir=~/.local/share/nvim/view//
" restore-view setting:
set viewoptions=cursor
" mks settings:
set sessionoptions=folds,help,resize,tabpages,winpos,winsize

" {{{1 Load local configuration, not using exrc since I use `prj-vim`
set modeline

" External Plugins - use pathogen only for old versions of vim
if !exists(':packadd')
	runtime pack/functional/opt/pathogen/autoload/pathogen.vim
	execute pathogen#infect()
end

runtime host-specific/$HOST.vim

" {{{1 Windows: WSL and MSYS2
" Neovim runs on top of a Windows installation on both, which supplies the PDF
" viewer and the clipboard.  $MSYSTEM is set by MSYS2's own shells (MINGW64,
" UCRT64, MSYS, ...), which is how Neovim - a native Windows build there - gets
" launched on such a system.
let s:msys2 = has('win32') && $MSYSTEM !=# ''
if has('wsl') || has('win32')
	" Windows' own SumatraPDF, by the path this flavour of Unix-on-Windows gives
	" the Windows filesystem. $USERNAME is set by Windows itself, so MSYS2 has it;
	" under WSL it arrives only if $WSLENV passes it through.
	let g:vimtex_view_general_viewer
	    \ = (has('wsl') ? '/mnt' : '') . '/c/Users/' . $USERNAME
	    \ . '/AppData/Local/SumatraPDF/SumatraPDF.exe'
	let g:vimtex_view_general_options
	    \ = '-reuse-instance -forward-search @tex @line @pdf'
endif
if has('wsl') || has('win32')
	" Needed on both, so that a plain yank reaches the provider set up below
	set clipboard=unnamedplus
	" Clipboard: exchanged with the workstation on the other end of the ssh
	" connection, over the TCP ports that `ssh-lab` reverse-forwards here - see
	" .bin/tcp-clip-get and .bin/tcp-clip-set, and windows/ssh/CLIPBOARD.md.
	" Without those ports - a plain `ssh lab` - both scripts fall back to
	" /dev/clipboard where there is one (MSYS2), which is the clipboard of that
	" one ssh connection.  That fallback also replaces the old clip.exe +
	" `Get-Clipboard -Raw` pair, which mangled non-ASCII text through the
	" console code page and needed the carriage returns stripped
	" (https://superuser.com/q/1902895/430539).
	"
	" The `zsh -c` is not decoration: where Neovim is a native Windows build,
	" provider/clipboard.vim splits a string command on spaces and execs it
	" directly, with no shell, so it cannot run a shebang script on its own.
	let g:clipboard = {
	\   'name': 'ssh-clipboard-forward',
	\   'copy': {
	\      '+': ['zsh', '-c', 'tcp-clip-set'],
	\      '*': ['zsh', '-c', 'tcp-clip-set'],
	\    },
	\   'paste': {
	\      '+': ['zsh', '-c', 'tcp-clip-get'],
	\      '*': ['zsh', '-c', 'tcp-clip-get'],
	\   },
	\ }
endif
" Naturally, use MSYS2's ZSH or git's Bash - I don't want to use cmd.exe:
if has('win32') && &shell =~? '\v(ba|z|k)?sh(\.exe)?$'
	" https://vi.stackexchange.com/q/22869/6411
	set shellcmdflag=-c
	set shellxescape=
	set shellxquote=
	set shellquote=
	set shellpipe=2>&1\|\ tee
	set shellredir=2>&1\|\ tee
endif
if s:msys2
	let $DISPLAY='windows'
	" Because we use `msys/man-db` on this system, which experiences a full UNIX
	" emulation, we want to revert the cygwin paths translation done (probably) by
	" Neovim. This fixes `:Man` commands.
	let $MANPATH = systemlist('cygpath --unix --path "' . $MANPATH . '"')[0]
	" Pin fugitive to Git for Windows, not whichever `git` $PATH resolves to -
	" under plain MSYS shells that's /usr/bin/git, which prints POSIX paths
	" (e.g. for COMMIT_EDITMSG) that native-win32 Neovim misresolves (it
	" treats a leading `/` as the current drive's root, silently dropping the
	" `msys64\` prefix MSYS2 itself would have translated it through).
	" (List form, not a string, since the path contains a space and fugitive
	" would otherwise split it on whitespace while parsing it as a command line.)
	let g:fugitive_git_executable = ['C:/Program Files/Git/mingw64/bin/git.exe']
endif

" {{{1 Nix and other systems
if isdirectory('/nix/store')
	augroup suda_smart_edit
		autocmd!
		autocmd BufEnter * nested call SudaBufEnter()
	augroup end

	" This is a wrapper function for suda#BufEnter that checks for some edge cases
	" in which I probably didn't want suda in the first place
	function SudaBufEnter()
		if !empty($NO_SUDA)
			return
		endif
		if &diff
			" disable if launched in diffmode in diff mode
			return
		endif
		let realpath = resolve(expand('<afile>'))
		if realpath =~ '^/nix' || realpath =~ '^/var'
			return
		endif
		call suda#BufEnter()
	endfunction
else
	" On Nix these come from the system's plugin set, elsewhere they are this
	" repo's submodules, installed imperatively
	packadd treesitter
	packadd blink.lib
	packadd blink
endif

" {{{1 True color
if has('termguicolors')
	" From some reason terminal colors like similar to those outside :term with
	" this
	set termguicolors
endif

if $DISPLAY ==# ''
	set showbreak=^
	set listchars=tab:>\ ,trail:-,extends:»,precedes:«,eol:¬
	" Used by ~/.zshrc and potentially other configs
	let $TERM_NO_ICONS_FONT=1
end

if has('nvim')
" These plugins don't abort errorlessly when vim is used with them
	packadd sonokai
	packadd fzf-lua
	packadd firenvim
	packadd treesitter-textobjects
	let g:sonokai_disable_terminal_colors = 1
	let g:sonokai_colors_override = {'bg0': ['#000000', '0']}
	colorscheme sonokai
	luafile $XDG_CONFIG_HOME/nvim/ide.lua
endif
let g:vsnip_snippet_dir = $XDG_CONFIG_HOME . '/nvim/snippets'

" {{{1 Modeline
" vim: foldmethod=marker
