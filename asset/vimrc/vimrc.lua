-- vimrc.lua
-- _vimrc と _gvimrc を統合した fevim 用の設定ファイル。
-- GUI 専用の設定は「GUI 関連」の if has('gui_running') ブロックにまとめてある。

local map = vim.keymap.set
local augroup = function(name) return vim.api.nvim_create_augroup(name, { clear = true }) end
local autocmd = vim.api.nvim_create_autocmd

-- プラグインが無くても以降の設定を止めないためのラッパー
local function try(f, ...)
  local ok, err = pcall(f, ...)
  if not ok then vim.notify('vimrc.lua: ' .. tostring(err)) end
end

--****************
--*** 基本設定 ***
--****************
-- viとの互換性をとらない
vim.opt.compatible = false

-- ビープ音を鳴らさない（t_vb は端末用のため不要）
vim.opt.visualbell = true

-- エラーメッセージの表示時にビープを鳴らさない
vim.opt.errorbells = false

--**********************
--*** 文字コード関連 ***
--**********************
-- デフォルトをUTF-8で読み込む
vim.opt.fileencoding = 'utf-8'

-- 改行コードの自動認識
vim.opt.fileformats = 'unix,dos,mac'

-- □とか○の文字があってもカーソル位置がずれないようにする
vim.opt.ambiwidth = 'double'

--********************
--*** ファイル関連 ***
--********************
local tmpdir = vim.fn.expand('$VIM/_tmp')

-- バックアップ作成用フォルダを指定
vim.opt.backup = true
vim.opt.backupdir = tmpdir

-- スワップ作成用フォルダを指定
vim.opt.swapfile = true
vim.opt.directory = tmpdir

-- undoファイルのフォルダを指定
vim.opt.undofile = true
vim.opt.undodir = tmpdir

-- viminfoファイルの場所を指定
vim.opt.viminfo:append('n' .. tmpdir .. '/viminfo.txt')

-- 他で書き換えられたら自動で読み直す
vim.opt.autoread = true

-- 編集中でも他のファイルのオープン可
vim.opt.hidden = true

-- ファイルタイプの関連付け
local ftdetect = augroup('MyFileTypeDetect')
-- Blender PythonをPythonとして読み込む
autocmd({ 'BufNewFile', 'BufRead' }, { group = ftdetect, pattern = '*.bpy', command = 'setf python' })
-- EG jsonファイルをjsonとして読み込む
autocmd({ 'BufNewFile', 'BufRead' }, { group = ftdetect, pattern = { '*.egs', '*.egp', '*.egj' }, command = 'setf javascript' })
-- HLSL
autocmd({ 'BufNewFile', 'BufRead' }, { group = ftdetect, pattern = '*.fx', command = 'set filetype=hlsl' })

--****************
--*** 編集関連 ***
--****************
-- 開いたファイルをカレントディレクトリにする
vim.opt.autochdir = true

-- ファイルタイプ別のインデント
local ftindent = augroup('fileTypeIndent')
-- Pythonの設定
autocmd('FileType', {
  group = ftindent,
  pattern = 'python',
  command = 'setlocal autoindent smartindent cinwords=if,elif,else,for,while,try,except,finally,def,class'
    .. ' tabstop=8 expandtab shiftwidth=4 softtabstop=4',
})
-- JavaScript / TypeScript はインデント幅 2
autocmd({ 'BufNewFile', 'BufRead' }, {
  group = ftindent,
  pattern = { '*.js', '*.ts' },
  command = 'setlocal tabstop=2 softtabstop=2 shiftwidth=2',
})

-- 改行時に前の行のインデントを継続する
vim.opt.autoindent = true

-- 改行時に入力された行の末尾に合わせて次の行のインデントを増減する
vim.opt.smartindent = true

-- C プログラムの自動インデントにする
vim.opt.cindent = true

-- switch case,namespace, public等でのインデント無効
vim.opt.cinoptions = ':0,g0,N-s,l1'

-- 自動改行・自動整形をさせない
vim.opt.formatoptions = 'q'

-- 改行時のコメントアウト自動継続を無効化
autocmd('FileType', { group = augroup('NoCommentContinue'), pattern = '*', command = 'set formatoptions-=ro' })

-- 上下の視界を確保
vim.opt.scrolloff = 1

-- マウスの入力を受け付ける
vim.opt.mouse = 'a'

-- タブをスペースで埋める
vim.opt.expandtab = true

-- タブ幅を設定する
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4

-- クリップボードをWindowsと連携
vim.opt.clipboard = 'unnamed,unnamedplus'

-- カーソルから行末までコピー
map('n', 'Y', 'y$')

-- 行が折り返されている時,上下移動が論理行単位ではなく表示行単位で行われるようにする
map('n', 'j', 'gj')
map('n', 'k', 'gk')
map('n', 'gj', 'j')
map('n', 'gk', 'k')

-- カーソル位置の単語をヤンクした文字列に置換
map('n', 'cy', 'ciw<C-r>0<ESC>:let@/=@1<CR>:noh<CR>', { silent = true })

-- カーソル位置以降の単語部分をヤンクした単語に置換
map('n', 'ciy', 'ce<C-r>0<ESC>:let@/=@1<CR>:noh<CR>', { silent = true })

-- バイナリ編集(xxd)モード（vim -b での起動、もしくは *.bin で起動）
local binary = augroup('BinaryXXD')
autocmd('BufReadPre', { group = binary, pattern = '*.bin', callback = function() vim.bo.binary = true end })
autocmd('BufReadPost', {
  group = binary,
  pattern = '*',
  callback = function()
    if vim.bo.binary then
      vim.cmd('silent %!xxd -g 1')
      vim.bo.filetype = 'xxd'
    end
  end,
})
autocmd('BufWritePre', {
  group = binary,
  pattern = '*',
  callback = function()
    if vim.bo.binary then vim.cmd('%!xxd -r') end
  end,
})
autocmd('BufWritePost', {
  group = binary,
  pattern = '*',
  callback = function()
    if vim.bo.binary then
      vim.cmd('silent %!xxd -g 1')
      vim.bo.modified = false
    end
  end,
})

-- Shift+Enterで補完
map('i', '<S-CR>', function()
  local col = vim.fn.col('.') - 1
  local prev = vim.fn.getline('.'):sub(col, col)
  if col == 0 or vim.fn.match(prev, [[\k]]) < 0 then
    return vim.keycode('<S-CR>')
  elseif vim.fn.pumvisible() == 1 then
    return vim.keycode('<C-N>')
  else
    return vim.keycode('<C-N><C-P>')
  end
end, { expr = true })

-- タブを半角スペースに埋めるかの切り替え
map('n', '<Space>s', function() vim.opt.expandtab = not vim.o.expandtab end)

-- 現在いるディレクトリをカレントディレクトリに設定する
map('n', '<Space>d', ':cd %:h<CR>')

--****************
--*** 検索関連 ***
--****************
-- HTMLのインデント
vim.g.html_indent_inctags = 'html,body,head,tbody'

-- 外部grepを設定する
vim.opt.grepprg = 'grep -nH'

-- grep, make後,結果があれば自動でQuickFixを表示する
autocmd('QuickFixCmdPost', {
  group = augroup('AutoQuickFix'),
  pattern = { 'make', 'grep', 'grepadd', 'vimgrep' },
  callback = function()
    if #vim.fn.getqflist() ~= 0 then vim.cmd('copen') end
  end,
})

-- コマンドモードで現在のパスを追加する
map('c', '%%', [[<C-R>=expand('%:p:h').'/'<CR>]])

-- Windows でもパスの区切り文字を / にする
vim.opt.shellslash = true

-- 大文字が含まれた場合のみ大文字小文字を区別して検索する
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- 検索時に最後まで行ったら最初に戻る
vim.opt.wrapscan = true

-- 検索文字列入力時に順次対象文字列にヒットさせない
vim.opt.incsearch = false

-- 再帰的な検索
vim.g.Grep_Shell_Quote_Char = '"'

-- 検索対象から除外するディレクトリ・ファイル
vim.g.Grep_Skip_Dirs = '.svn .git'
vim.g.Grep_Skip_Files = '*.bak *~'

-- 検索後に画面の中央にする
map('n', 'n', 'nzz')
map('n', 'N', 'Nzz')

-- 検索ワードをセット
-- cmd: 検索文字列を無名レジスタへヤンクする normal コマンド / word: 単語単位にするか
function _G.MySetSearch(cmd, word)
  local saved_reg = vim.fn.getreg('"')
  if cmd ~= '' then vim.cmd('silent normal! ' .. cmd) end
  local pattern = vim.fn.escape(vim.fn.getreg('"'), [[\/.*$^~[]])
  pattern = pattern:gsub('\n$', '')
  if word then pattern = [[\<]] .. pattern .. [[\>]] end
  vim.fn.setreg('/', pattern)
  vim.fn.setreg('"', saved_reg)
end

local function set_search(cmd, word)
  return ([[:<C-u>lua MySetSearch('%s', %s)<CR>:let &hlsearch=&hlsearch<CR>]]):format(cmd, word and 'true' or 'false')
end

-- カーソル位置の単語を単語単位の検索文字列に設定
map('n', '*', set_search('""yiw', true), { silent = true })

-- カーソル位置の単語を非単語単位の検索文字列に設定
map('n', 'g*', set_search('""yiw'), { silent = true })

-- カーソル位置から単語の末尾までを検索文字列に設定
map('n', '&', set_search('""ye'), { silent = true })

-- 文字列選択中なら選択文字列を検索レジスタに設定
map('v', '*', set_search('""vgvy'), { silent = true })
map('v', '&', set_search('""vgvy'), { silent = true })

-- 検索後の強調表示を解除する
map('n', '#', ':noh<CR>', { silent = true })

--****************
--*** 装飾関連 ***
--****************
-- カラースキームの設定（後続の highlight 設定を消さないよう先に読み込む）
vim.cmd.colorscheme('hybrid')

-- シンタックスハイライトを有効
vim.cmd('syntax on')

-- 行番号を表示
vim.opt.number = true

-- 行番号を印刷
vim.opt.printoptions = 'number:y'

-- 不可視文字の表示
vim.opt.list = true
vim.opt.listchars = 'eol:$,tab:<-,extends:<,trail:_'

-- カーソル行・列を強調
vim.opt.cursorline = true
vim.opt.cursorcolumn = true

-- カレントウィンドウにのみ罫線
local cch = augroup('cch')
autocmd('WinLeave', { group = cch, pattern = '*', command = 'set nocursorcolumn nocursorline' })
autocmd({ 'WinEnter', 'BufRead' }, { group = cch, pattern = '*', command = 'set cursorcolumn cursorline' })

-- 色の設定
vim.cmd([[
  " 不可視文字
  highlight SpecialKey term=underline ctermfg=darkgray guifg=#3d3d3d
  " カーソル行・列
  highlight CursorLine ctermbg=DarkGrey
  highlight CursorColumn ctermbg=DarkGrey
  " 全角スペース
  highlight ZenkakuSpace cterm=underline ctermfg=lightblue guibg=#3d3d3d
  " 改行文字
  highlight EOL guifg=#3d3d3d
  " ポップアップメニュー
  highlight Pmenu guibg=#0000aa
  highlight PmenuSel guibg=#ffffff guifg=#555555
  highlight PmenuSbar guibg=#ffff00
  " 検索語
  highlight Search guibg=#008db7 guifg=White
]])

-- 全角スペース・改行文字を視覚化
local visualize = augroup('VisualizeChars')
autocmd({ 'BufNewFile', 'BufRead' }, { group = visualize, pattern = '*', command = 'match ZenkakuSpace /　/' })
autocmd({ 'BufNewFile', 'BufRead' }, { group = visualize, pattern = '*', command = '2match EOL /$/' })

-- 日本語入力ON時のカーソルの色を設定
if vim.fn.has('multi_byte_ime') == 1 or vim.fn.has('xim') == 1 then
  vim.cmd('highlight CursorIM guibg=Red guifg=NONE')
end

-- 入力モード時、ステータスラインのカラーを変更
local insert_hook = augroup('InsertHook')
autocmd('InsertEnter', { group = insert_hook, pattern = '*', command = 'highlight StatusLine guifg=#ccdc90 guibg=#2E4340' })
autocmd('InsertLeave', { group = insert_hook, pattern = '*', command = 'highlight StatusLine guifg=#2E4340 guibg=#ccdc90' })

-- 入力中のコマンドをステータスに表示
vim.opt.showcmd = true

-- 括弧入力時の対応する括弧を表示
vim.opt.showmatch = true

-- 対応する括弧をハイライトさせない
vim.g.loaded_matchparen = 1

-- 検索結果文字列のハイライトを有効
vim.opt.hlsearch = true

-- ステータスラインを常に表示
vim.opt.laststatus = 2

-- ステータスラインに文字コードと改行文字、Syntastic のエラーを表示
vim.opt.statusline = [[%<%f %m%r%h%w%{'['.(&fenc!=''?&fenc:&enc).']['.&ff.']'}%=%l,%c%V%8P]]
  .. [[%#warningmsg#%{exists('*SyntasticStatuslineFlag')?SyntasticStatuslineFlag():''}%*]]

--**************
--* GUI 関連 *
--**************
if vim.fn.has('gui_running') == 1 then
  -- ウィンドウの大きさの設定（位置は fevim が画面中央に配置する）
  autocmd('GUIEnter', { group = augroup('GuiWindow'), pattern = '*', command = 'winsize 180 50' })

  -- フォントの設定
  vim.opt.guifont = 'Consolas:h12,Lucida_Console:h12:w5'
  vim.opt.guifontwide = 'MS_Gothic:h12'
  vim.opt.printfont = 'Consolas:h8,Lucida_Console:h12:w5'

  -- ツールバー非表示
  vim.opt.guioptions:remove('T')
end

--**************
--* マップ定義 *
--**************

----------------
-- Split Window
----------------
map('n', 's', '<Nop>')
-- ウィンドウを水平分割する
map('n', 'ss', ':<C-u>sp<CR>')
-- ウィンドウを垂直分割する
map('n', 'sv', ':<C-u>vs<CR>')
-- ウィンドウの上/下/左/右/次に移動する
map('n', 'sk', '<C-w>k')
map('n', 'sj', '<C-w>j')
map('n', 'sh', '<C-w>h')
map('n', 'sl', '<C-w>l')
map('n', 'sn', '<C-w>w')
-- ウィンドウの縦横最大化
map('n', 'so', '<C-w>_<C-w>')
-- ウィンドウの大きさを揃える
map('n', 's=', '<C-w>=')
-- ウィンドウそのものを上/下/左/右に移動する
map('n', 'sK', '<C-w>K')
map('n', 'sJ', '<C-w>J')
map('n', 'sH', '<C-w>H')
map('n', 'sL', '<C-w>L')
-- ウィンドウそのものを回転させる
map('n', 'sr', '<C-w>r')
-- ウィンドウの幅・高さを増減する（vim-submode）
try(function()
  for _, k in ipairs({ '>', '<', '+', '-' }) do
    vim.fn['submode#enter_with']('bufmove', 'n', '', 's' .. k, '<C-w>' .. k)
    vim.fn['submode#map']('bufmove', 'n', '', k, '<C-w>' .. k)
  end
end)

-------
-- Tab
-------
-- Shift+TAB: 次のタブ
map('n', '<S-TAB>', ':tabnext<CR>')
-- Ctrl+TAB: 前のタブ
map('n', '<C-TAB>', ':tabprevious<CR>')
-- 新しいタブを開く
map('n', '<Space>t', ':tabnew<CR>')

----------
-- Scroll
----------
map('n', '<S-SPACE>', '<C-d>')
map('n', '<C-SPACE>', '<C-u>')

----------------
-- vim-fontzoom
----------------
-- 現在のフォントサイズを表示する
map('n', 'fz', ':Fontzoom<CR>')
-- フォントサイズを大きくする
map('n', '+', ':Fontzoom +1<CR>')
-- フォントサイズを小さくする
map('n', '-', ':Fontzoom -1<CR>')
-- デフォルトのフォントのサイズに戻す
map('n', 'fd', ':Fontzoom!<CR>')

--------------
-- CommentOut (caw.vim)
--------------
map({ 'n', 'v' }, '<SPACE>x', '<Plug>(caw:i:toggle)', { remap = true })
map({ 'n', 'v' }, '<SPACE>c', '<Plug>(caw:a:toggle)', { remap = true })

---------
-- Unite
---------
-- unite prefix key.
map('n', '[unite]', '<Nop>')
map('n', '<Space>u', '[unite]', { remap = true })
-- インサートモードで開始しない
vim.g.unite_enable_start_insert = 0
-- 最近開いたファイル履歴の保存数
vim.g.unite_source_file_mru_limit = 50
-- file_mruの表示フォーマットを指定。空にすると表示スピードが高速化される
vim.g.unite_source_file_mru_filename_format = ''
-- Unite タブ一覧
map('n', '[unite]t', ':<C-u>Unite tab<CR>', { silent = true })
-- 現在開いているファイルのディレクトリ下のファイル一覧,開いていない場合はカレントディレクトリ
map('n', '[unite]f', ':<C-u>UniteWithBufferDir -buffer-name=files file<CR>', { silent = true })
-- 最近使用したファイル一覧
map('n', '[unite]u', ':<C-u>Unite file_mru<CR>', { silent = true })
-- バッファ一覧
map('n', '[unite]b', ':<C-u>Unite buffer<CR>', { silent = true })
-- レジスタ一覧
map('n', '[unite]r', ':<C-u>Unite -buffer-name=register register<CR>', { silent = true })
-- ブックマーク一覧
map('n', '[unite]m', ':<C-u>Unite bookmark<CR>', { silent = true })
-- ブックマークに追加
map('n', '[unite]a', ':<C-u>UniteBookmarkAdd<CR>', { silent = true })
-- uniteを開いている間のキーマッピング
autocmd('FileType', {
  group = augroup('UniteMySettings'),
  pattern = 'unite',
  callback = function()
    local bufexpr = { buffer = true, silent = true, expr = true }
    -- ESCでuniteを終了
    map('n', '<ESC>', '<Plug>(unite_exit)', { buffer = true, remap = true })
    -- 入力モードのときjjでノーマルモードに移動
    map('i', 'jj', '<Plug>(unite_insert_leave)', { buffer = true, remap = true })
    -- 入力モードのときctrl+wでバックスラッシュも削除
    map('i', '<C-w>', '<Plug>(unite_delete_backward_path)', { buffer = true, remap = true })
    -- ctrl+jで縦に分割して開く
    map({ 'n', 'i' }, '<C-j>', [[unite#do_action('split')]], bufexpr)
    -- ctrl+lで横に分割して開く
    map({ 'n', 'i' }, '<C-l>', [[unite#do_action('vsplit')]], bufexpr)
    -- ctrl+oでその場所に開く
    map({ 'n', 'i' }, '<C-o>', [[unite#do_action('open')]], bufexpr)
  end,
})

------------
-- VimFiler
------------
vim.g.vimfiler_enable_auto_cd = 1
vim.g.vimfiler_as_default_explorer = 1
-- VimFilerを起動する
map('n', '<Space>v', ':VimFiler<CR>')
-- 新しいタブを開いてVimFilerを起動する
map('n', '<Space>f', ':tabnew<CR>:VimFiler<CR>')

-----------
-- VimProc
-----------
vim.g.vimproc_dll_path = '$VIM/vim74/autoload/vimproc_win64.dll'

-----------
-- taglist
-----------
vim.g.Tlist_Ctags_Cmd = 'ctags'           -- ctagsのコマンド
vim.g.Tlist_GainFocus_On_ToggleOpen = 1   -- taglistをOpen時にフォーカスする
vim.g.Tlist_Show_One_File = 1             -- 現在表示中のファイルのみのタグしか表示しない
vim.g.Tlist_Use_Right_Window = 1          -- 右側にtag listのウインドウを表示する
vim.g.Tlist_Exit_OnlyWindow = 1           -- taglistのウインドウだけならVimを閉じる
map({ 'n', 'v', 'o' }, '<SPACE>l', ':TlistToggle<CR>', { remap = true })
map({ 'n', 'v', 'o' }, '<SPACE>k', ':TlistUpdate<CR>', { remap = true })

-------------------------
-- Syntastic(Javascript)
-------------------------
vim.g.syntastic_javascript_checkers = { 'eslint' }
vim.g.syntastic_mode_map = {
  mode = 'passive',
  active_filetypes = { 'ruby', 'javascript' },
  passive_filetypes = {},
}
vim.g.syntastic_javascript_eslint_args = '--white --undef --nomen --regexp --plusplus --bitwise --newcap --sloppy --vars'
-- エラー行にsignを表示
vim.g.syntastic_enable_signs = 1
-- location listを常に更新
vim.g.syntastic_always_populate_loc_list = 1
-- location listを常に表示しない
vim.g.syntastic_auto_loc_list = 0
-- ファイルを開いた時にチェックを開始する
vim.g.syntastic_check_on_open = 1
-- wqで終了するときもチェックする
vim.g.syntastic_check_on_wq = 1
