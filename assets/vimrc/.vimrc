".vimrc/_vimrc

"****************
"*** 基本設定 ***
"****************
"viとの互換性をとらない
set nocompatible

"ビープ音を鳴らさない
set vb t_vb=

"エラーメッセージの表示時にビープを鳴らさない
set noerrorbells

"**********************
"*** 文字コード関連 ***
"**********************
" デフォルトをUTF-8で読み込む
set fenc=utf-8

" 改行コードの自動認識
set fileformats=unix,dos,mac

" □とか○の文字があってもカーソル位置がずれないようにする
if exists('&ambiwidth')
    set ambiwidth=double
endif

"****************
"*** 編集関連 ***
"****************
" 開いたファイルをカレントディレクトリにする
:set autochdir

" Pythonの設定
autocmd FileType python setl autoindent
autocmd FileType python setl smartindent cinwords=if,elif,else,for,while,try,except,finally,def,class
autocmd FileType python setl tabstop=8 expandtab shiftwidth=4 softtabstop=4

"カーソルから行末までコピー
nnoremap Y y$

"行が折り返されている時,上下移動が論理行単位ではなく表示行単位で行われるようにする
nnoremap j gj
nnoremap k gk
nnoremap gj j
nnoremap gk k

" 改行時に前の行のインデントを継続する
set autoindent

" 改行時に入力された行の末尾に合わせて次の行のインデントを増減する
set smartindent

" C プログラムの自動インデントにする
set cindent

"自動改行をさせない
set formatoptions=q

"編集しているファイルを自動的にカレントディレクトリにする
" :set autochdir

" 上下8行の視界を確保
set scrolloff=1

"マウスの入力を受け付ける
set mouse=a

"タブをスペースで埋める
set expandtab

"改行時のコメントアウト自動継続を無効化
autocmd FileType * set formatoptions-=ro

"クリップボードをWindowsと連携
set clipboard=unnamed,unnamedplus

"カーソル位置の単語をヤンクした文字列に置換
nnoremap <silent> cy ciw<C-r>0<ESC>:let@/=@1<CR>:noh<CR>

"カーソル位置以降の単語部分をヤンクした単語に置換
nnoremap <silent> ciy   ce<C-r>0<ESC>:let@/=@1<CR>:noh<CR>

"バイナリ編集(xxd)モード（vim -b での起動、もしくは *.bin で起動）
augroup BinaryXXD
    autocmd!
    autocmd BufReadPre   *.bin let &binary =1
    autocmd BufReadPost  * if &binary | silent %!xxd -g 1
    autocmd BufReadPost  * set ft=xxd | endif
    autocmd BufWritePre  * if &binary | %!xxd -r | endif
    autocmd BufWritePost * if &binary | silent %!xxd -g 1
    autocmd BufWritePost * set nomod | endif
augroup END

"Shift+Enterで補完
function! InsertTabWrapper()
    let col = col('.') - 1
    if !col || getline('.')[col - 1] !~ '\k'
        return "\<S-CR>"
    else
        if pumvisible()
            return "\<C-N>"
        else
            return "\<C-N>\<C-P>"
        end
    endif
endfunction

" Remap the tab key to select action with InsertTabWrapper
inoremap <S-CR> <c-r>=InsertTabWrapper()<cr>
" }}} Autocompletion using the TAB key


"****************
"*** 検索関連 ***
"****************
"HTMLのインデント
:let g:html_indent_inctags = "html,body,head,tbody"

"外部grepを設定する
set grepprg=grep\ -nH | cw

" grep, make後,自動でQuickFixを表示する
autocmd QuickfixCmdPost make,grep,grepadd,vimgrep if len(getqflist()) != 0 | copen | endif

" grep結果をステータスラインに表示する
setlocal statusline+=\ %L

"コマンドモードで現在のパスを追加する
cnoremap %% <C-R>=expand('%:p:h').'/'<cr>

" Windows でもパスの区切り文字を / にする
set shellslash

"grep実行後、自動的にQuickFixを開く
au QuickfixCmdPost grep,grepadd,vimgrep copen

"大文字が含まれた場合のみ大文字小文字を区別して検索する
set ignorecase

"検索文字列に大文字が含まれている場合は区別して検索
set smartcase

"検索時に最後まで行ったら最初に戻らない
set wrapscan

"検索文字列入力時に順次対象文字列にヒットさせない
set noincsearch

"再帰的な検索
let Grep_Shell_Quote_Char = '"'

"検索対象から除外するディレクトリ・ファイル
let Grep_Skip_Dirs = '.svn'
let Grep_Skip_Dirs = '.git'
let Grep_Skip_Files = '*.bak *~'

"検索後に画面の中央にする
nmap n nzz
nmap N Nzz

"カーソル位置の単語を単語単位の検索文字列に設定
nnoremap <silent> * :<C-u>call MySetSearch('""yiw', 'word')<CR>:let &hlsearch=&hlsearch<CR>

"カーソル位置の単語を非単語単位の検索文字列に設定
nnoremap <silent> g* :<C-u>call MySetSearch('""yiw')<CR>:let &hlsearch=&hlsearch<CR>

"カーソル位置から単語の末尾までを検索文字列に設定
nnoremap <silent> &  :<C-u>call MySetSearch('""ye')<CR>:let &hlsearch=&hlsearch<CR>

"文字列選択中なら選択文字列を検索レジスタに設定
vnoremap <silent> * :<C-u>call MySetSearch('""vgvy')<CR>:let &hlsearch=&hlsearch<CR>
vnoremap <silent> & :<C-u>call MySetSearch('""vgvy')<CR>:let &hlsearch=&hlsearch<CR>

 "検索後の強調表示を解除する
nnoremap <silent> # :noh<CR>

"検索ワードをセット
function! MySetSearch(cmd, ...)
    let saved_reg = @"
    if a:cmd != ''
        silent exec 'normal! '.a:cmd
    endif
    let pattern = escape(@", '\\/.*$^~[]')
    let pattern = substitute(pattern, '\n$', '', '')
    if a:0 > 0
        let pattern = '\<'.pattern.'\>'
    endif
    let @/ = pattern
    let @" = saved_reg
endfunction 

"****************
"*** 装飾関連 ***
"****************
"タブ幅を設定する
set tabstop=4
set shiftwidth=4

"シンタックスハイライトを有効
if has("syntax")
    syntax on
endif

"行番号を表示
set number

"行番号を印刷
set printoptions=number:y

"不可視文字の表示
set list

"不可視文字の表示方法
set listchars=eol:$,tab:<-,extends:<,trail:_

"不可視文字の色設定
highlight SpecialKey term=underline ctermfg=darkgray guifg=#3d3d3d

"カーソル行を強調
set cursorline

"カーソル行のカラーを設定
highlight CursorLine ctermbg=DarkGrey

"カーソル列を強調
set cursorcolumn

"カーソル列のカラーを設定
highlight CursorColumn ctermbg=DarkGrey

" カレントウィンドウにのみ罫線
augroup cch
    autocmd! cch
    autocmd WinLeave * set nocursorcolumn nocursorline
    autocmd WinEnter,BufRead * set cursorcolumn cursorline
augroup END


"全角スペースを視覚化
highlight ZenkakuSpace cterm=underline ctermfg=lightblue guibg=#3d3d3d
au BufNewFile,BufRead * match ZenkakuSpace /　/

"改行文字のカラーを設定
highlight EOL guifg=#3d3d3d
au BufNewFile,BufRead * 2match EOL /$/

"入力中のコマンドをステータスに表示
set showcmd

"括弧入力時の対応する括弧を表示
set showmatch

"検索結果文字列のハイライトを有効
set hlsearch

"入力モード時、ステータスラインのカラーを変更
augroup InsertHook
    autocmd!
    autocmd InsertEnter * highlight StatusLine guifg=#ccdc90 guibg=#2E4340
    autocmd InsertLeave * highlight StatusLine guifg=#2E4340 guibg=#ccdc90
augroup END

"ステータスラインを常に表示
set laststatus=2

"ステータスラインに文字コードと改行文字を表示
set statusline=%<%f\ %m%r%h%w%{'['.(&fenc!=''?&fenc:&enc).']['.&ff.']'}%=%l,%c%V%8P

" ポップアップメニューのカラーを設定
highlight Pmenu guibg=#0000aa
highlight PmenuSel guibg=#ffffff guifg=#555555
highlight PmenuSbar guibg=#ffff00

"switch case,namespace, public等でのインデント無効
set cino=:0,g0,N-s,l1

" 日本語入力ON時のカーソルの色を設定
if has('multi_byte_ime') || has('xim')
    highlight CursorIM guibg=Red guifg=NONE
endif

"対応する括弧をハイライトさせない
let loaded_matchparen = 1

"検索語のカラーを設定
highlight Search guibg=#008db7 guifg=White

"HLSL1
autocmd BufNewFile,BufRead *.fx set filetype=hlsl
