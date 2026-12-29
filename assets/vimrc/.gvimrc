".gvimrc

"****************
"*** 基本設定 ***
"****************
"viとの互換性をとらない
set nocompatible

"ビープ音を鳴らさない
set vb t_vb=

"エラーメッセージの表示時にビープを鳴らさない
set noerrorbells

augroup fileTypeIndent
    autocmd!
    autocmd BufNewFile,BufRead *.js setlocal tabstop=2 softtabstop=2 shiftwidth=2
    autocmd BufNewFile,BufRead *.ts setlocal tabstop=2 softtabstop=2 shiftwidth=2
augroup END

"自動整形をオフにする
set formatoptions=q

"****************
"*** 装飾関連 ***
"****************
"ウィンドウの位置の設定
"autocmd GUIEnter * winpos 10 70
" Center the gvim window on startup
if has("win32")
    let s:screen_width = winwidth(0)
    let s:screen_height = winheight(0)
    let s:window_width = 800  " Set your desired window width
    let s:window_height = 600 " Set your desired window height
    let s:pos_x = (s:screen_width - s:window_width) / 2
    let s:pos_y = (s:screen_height - s:window_height) / 2
    execute "winpos" s:pos_x s:pos_y
endif

"ウィンドウの大きさの設定
autocmd GUIEnter * winsize 180 50

"カラースキームの設定(hybrid or hybrid)
colorscheme hybrid

"フォントの設定
set guifont=Consolas:h12,Lucida_Console:h12:w5 guifontwide=MS_Gothic:h12
set printfont=Consolas:h8,Lucida_Console:h12:w5 guifontwide=MS_Gothic:h12

"ツールバー非表示
set guioptions-=T

"ステータスラインに文字コードと改行文字を表示
set statusline=%<%f\ %m%r%h%w%{'['.(&fenc!=''?&fenc:&enc).']['.&ff.']'}%=%l,%c%V%8P

"********************
"*** ファイル関連 ***
"********************

"バックアップ作成用フォルダを指定
" set nobackup
set backup
set backupdir=$VIM/_tmp

"スワップ作成用フォルダを指定
" :set noswapfile
set swapfile
set directory=$VIM/_tmp

"undoファイルのフォルダを指定
set undofile
set undodir=$VIM/_tmp

"viminfoファイルの場所を指定
set viminfo+=n$VIM/_tmp/viminfo.txt

"他で書き換えられたら自動で読み直す
set autoread

"編集中でも他のファイルのオープン可
set hidden

" Blender PythonをPythonとして読み込む
au BufNewFile,BufRead *.bpy setf python

"EG jsonファイルをjsonとして読み込む
au BufNewFile,BufRead *.egs setf javascript
au BufNewFile,BufRead *.egp setf javascript
au BufNewFile,BufRead *.egj setf javascript

"**************
"* マップ定義 *
"**************

"----------------
"| vim-fontzoom |
"----------------
" 現在のフォントサイズを表示する
nnoremap fz :Fontzoom<CR>
" フォントサイズを大きくする
nnoremap + :Fontzoom +1<CR>
" フォントサイズを小さくする
nnoremap - :Fontzoom -1<CR>
" デフォルトのフォントのサイズに戻す
nnoremap fd :Fontzoom!<CR>

"----------------
"| Split Window |
"----------------
nnoremap s <Nop>
"ウィンドウを水平分割する
nnoremap ss :<C-u>sp<CR>
"ウィンドウを垂直分割する
nnoremap sv :<C-u>vs<CR>
"ウィンドウの上に移動する
nnoremap sk <C-w>k
"ウィンドウの下に移動する
nnoremap sj <C-w>j
"ウィンドウの左に移動する
nnoremap sh <C-w>h
"ウィンドウの右に移動する
nnoremap sl <C-w>l
"ウィンドウの次に移動する
nnoremap sn <C-w>w
"ウィンドウの縦横最大化
nnoremap so <C-w>_<C-w>
"ウィンドウの大きさを揃える
nnoremap s= <C-w>=
"ウィンドウそのものを上に移動する
nnoremap sK <C-w>K
"ウィンドウそのものを下に移動する
nnoremap sJ <C-w>J
"ウィンドウそのものを左に移動する
nnoremap sH <C-w>H
"ウィンドウそのものを右に移動する
nnoremap sL <C-w>L
"ウィンドウそのものを回転させる
nnoremap sr <C-w>r
"ウィンドウの幅を増やす
call submode#enter_with('bufmove', 'n', '', 's>', '<C-w>>')
"ウィンドウの幅を減らす
call submode#enter_with('bufmove', 'n', '', 's<', '<C-w><')
"ウィンドウの高さを増やす
call submode#enter_with('bufmove', 'n', '', 's+', '<C-w>+')
"ウィンドウの高さを減らす
call submode#enter_with('bufmove', 'n', '', 's-', '<C-w>-')
call submode#map('bufmove', 'n', '', '>', '<C-w>>')
call submode#map('bufmove', 'n', '', '<', '<C-w><')
call submode#map('bufmove', 'n', '', '+', '<C-w>+')
call submode#map('bufmove', 'n', '', '-', '<C-w>-')

"-------
"| Tab |
"-------

"Ctrl+TAB:     前のタブ
nnoremap <S-TAB> :tabnext<CR>

"Shift+TAB:    次のタブ
nnoremap <C-TAB> :tabprevious<CR>

"新しいタブを開く
nmap <Space>t :tabnew<CR>

"タブを半角スペースに埋めるかの切り替え
nmap <SPACE>s :call ExpandTabToggle()<CR>

"----------
"| Scroll |
"----------

" nnoremap <S-SPACE> <PageDown>
nnoremap <S-SPACE> <C-d>

" nnoremap <C-SPACE> <PageUp>
nnoremap <C-SPACE> <C-u>

"--------------
"| CommentOut |
"--------------
nmap <SPACE>x <PLUG>(caw:i:toggle)
vmap <SPACE>x <PLUG>(caw:i:toggle)
nmap <SPACE>c <PLUG>(caw:a:toggle)
vmap <SPACE>c <PLUG>(caw:a:toggle)

"---------
"| Unite |
"---------
"unite prefix key.
nnoremap [unite] <Nop>
nmap <Space>u [unite]
"unite general settings
"インサートモードで開始
let g:unite_enable_start_insert = 0
"最近開いたファイル履歴の保存数
let g:unite_source_file_mru_limit = 50
"file_mruの表示フォーマットを指定。空にすると表示スピードが高速化される
let g:unite_source_file_mru_filename_format = ''
"Unite タブ一覧
nnoremap <silent> [unite]t :<C-u>Unite tab<CR>
"現在開いているファイルのディレクトリ下のファイル一覧,開いていない場合はカレントディレクトリ
nnoremap <silent> [unite]f :<C-u>UniteWithBufferDir -buffer-name=files file<CR>
"最近使用したファイル一覧
nnoremap <silent> [unite]u :<C-u>Unite file_mru<CR>
"バッファ一覧
nnoremap <silent> [unite]b :<C-u>Unite buffer<CR>
"レジスタ一覧
nnoremap <silent> [unite]r :<C-u>Unite -buffer-name=register register<CR>
"ブックマーク一覧
nnoremap <silent> [unite]m :<C-u>Unite bookmark<CR>
"ブックマークに追加
nnoremap <silent> [unite]a :<C-u>UniteBookmarkAdd<CR>
"uniteを開いている間のキーマッピング
autocmd FileType unite call s:unite_my_settings()
function! s:unite_my_settings()"{{{
    "ESCでuniteを終了
    nmap <buffer> <ESC> <Plug>(unite_exit)
    "入力モードのときjjでノーマルモードに移動
    imap <buffer> jj <Plug>(unite_insert_leave)
    "入力モードのときctrl+wでバックスラッシュも削除
    imap <buffer> <C-w> <Plug>(unite_delete_backward_path)
    "ctrl+jで縦に分割して開く
    nnoremap <silent> <buffer> <expr> <C-j> unite#do_action('split')
    inoremap <silent> <buffer> <expr> <C-j> unite#do_action('split')
    "ctrl+jで横に分割して開く
    nnoremap <silent> <buffer> <expr> <C-l> unite#do_action('vsplit')
    inoremap <silent> <buffer> <expr> <C-l> unite#do_action('vsplit')
    "ctrl+oでその場所に開く
    nnoremap <silent> <buffer> <expr> <C-o> unite#do_action('open')
    inoremap <silent> <buffer> <expr> <C-o> unite#do_action('open')
endfunction"}}}

"------------
"| VimFiler |
"------------
let g:vimfiler_enable_auto_cd = 1
let g:vimfiler_as_default_explorer = 1
"VimFilerを起動する
nmap <Space>v :VimFiler<CR>
"新しいタブを開いてVimFilerを起動する
nmap <Space>f :tabnew<CR>:VimFiler<CR>
function ExpandTabToggle()
    if &expandtab =='1'
        set noexpandtab
    else
        set expandtab
    endif
endfunction

" 現在いるディレクトリをカレントディレクトリに設定する
nmap <Space>d :cd %:h<CR>

"-----------
"| VimProc |
"-----------
let g:vimproc_dll_path = "$VIM/vim74/autoload/vimproc_win64.dll"

"-----------
"| taglist |
"-----------
let Tlist_Ctags_Cmd = "ctags"         " ctagsのコマンド
let Tlist_GainFocus_On_ToggleOpen = 1 "taglistをOpen時にフォーカスする
let Tlist_Show_One_File = 1           "現在表示中のファイルのみのタグしか表示しない
let Tlist_Use_Right_Window = 1        "右側にtag listのウインドうを表示する
let Tlist_Exit_OnlyWindow = 1         " taglistのウインドウだけならVimを閉じる
map <SPACE>l :TlistToggle<CR>
map <SPACE>k :TlistUpdate<CR>

"-------------------------
"| Syntastic(Javascript) |
"-------------------------
let g:syntastic_javascript_checkers=['eslint']
let g:syntastic_mode_map = { 'mode': 'passive',
                           \ 'active_filetypes': ['ruby', 'javascript'],
                           \ 'passive_filetypes': [] }
let g:syntastic_javascript_eslint_args = "--white --undef --nomen --regexp --plusplus --bitwise --newcap --sloppy --vars"
set statusline+=%#warningmsg#
set statusline+=%{SyntasticStatuslineFlag()}
set statusline+=%*

" エラー行にsignを表示
let g:syntastic_enable_signs = 1

" location listを常に更新
let g:syntastic_always_populate_loc_list = 1

" location listを常に表示
let g:syntastic_auto_loc_list = 0

" ファイルを開いた時にチェックを開始する
let g:syntastic_check_on_open = 1

" wqで終了するときもチェックする
let g:syntastic_check_on_wq = 1
