" 编辑辅助模块：清空 buffer、去除行尾空白、按 commentstring 切换注释。
" gc 作为操作符支持 gc{motion}，gcc 注释当前行（可带计数）。

function! s:Warn(message) abort
  echohl WarningMsg
  echom 'Vim edit: ' . a:message
  echohl None
endfunction

function! s:Editable() abort
  if &buftype !=# '' || !&modifiable || &readonly
    call s:Warn('current buffer is not an editable file')
    return 0
  endif
  return 1
endfunction

function! s:ClearBuffer() abort
  if s:Editable()
    %delete _
  endif
endfunction

" 某些旧 Vim 的 trim() 没有方向参数；仅启用实际支持右侧裁剪的实现。
let s:trim_right = 0
if exists('*trim')
  try
    let s:trim_right = trim(' x ', " \t", 2) ==# ' x'
  catch /E118:/
  endtry
endif

function! s:TrimWhitespace() abort
  if !s:Editable()
    return
  endif
  let view = winsaveview()
  try
    " 按块查看字节数，长行区域从末尾裁剪；相邻短行仍合并为一次原生替换。
    " 不按全文平均长度判断，避免漏掉大量短行之间的单条巨型行。
    let first = 1
    let last = line('$')
    if s:trim_right
      for start in range(1, last, 256)
        let stop = min([last, start + 255])
        if line2byte(stop + 1) - line2byte(start) < 512 * (stop - start + 1)
          continue
        endif
        if first < start
          execute 'keeppatterns ' . first . ',' . (start - 1) . 's/\s\+$//e'
        endif
        for lnum in range(start, stop)
          let previous = getline(lnum)
          let trimmed = trim(previous, " \t", 2)
          " 不触碰未改变的行，避免空操作产生修改、撤销记录或 LSP 同步。
          if trimmed !=# previous
            call setline(lnum, trimmed)
          endif
        endfor
        let first = stop + 1
      endfor
    endif
    if first <= last
      execute 'keeppatterns ' . first . ',' . last . 's/\s\+$//e'
    endif
  finally
    " keeppatterns 已保留搜索；重写 @/ 反而会把向后搜索重置为向前。
    call winrestview(view)
  endtry
endfunction

function! s:TrimOnSave() abort
  if !get(b:, 'vimrc_lite_trim_on_save', get(g:, 'vimrc_lite_trim_on_save', 1))
        \ || &buftype !=# '' || !&modifiable || &readonly || &binary
        \ || &filetype ==# 'markdown' || get(b:, 'vimrc_lite_large_file', 0)
    return
  endif
  let types = get(g:, 'vimrc_lite_trim_filetypes', ['python', 'c', 'cpp', 'cuda',
        \ 'vim', 'sh', 'rust'])
  let limit = get(g:, 'vimrc_lite_large_file_bytes', 1024 * 1024)
  if index(types, &filetype) >= 0 && (limit <= 0 || line2byte(line('$') + 1) <= limit)
    call s:TrimWhitespace()
  endif
endfunction

augroup vimrc_lite_trim
  autocmd!
  autocmd BufWritePre * call s:TrimOnSave()
augroup END

" 按整行移动，保留原缩进及可视选择，文件边界处无需报错。
function! s:MoveLines(delta, visual) abort
  if !s:Editable()
    return
  endif
  let first = a:visual ? line("'<") : line('.')
  let last = a:visual ? line("'>") : first
  let shift = min([line('$') - last, max([1 - first, a:delta])])
  let column = col('.')
  if shift != 0
    let target = shift < 0 ? first + shift - 1 : last + shift
    execute 'silent ' . first . ',' . last . 'move ' . target
    if !a:visual
      call cursor(first + shift, column)
    endif
  endif
  if a:visual
    normal! gv
  endif
endfunction

for [s:key, s:step] in [['[e', -1], [']e', 1], ['<A-Up>', -1], ['<A-Down>', 1]]
  let s:move = 'noremap <silent> ' . s:key . ' :<C-u>call <SID>MoveLines(' . s:step
  execute 'n' . s:move . ' * v:count1, 0)<CR>'
  execute 'x' . s:move . ' * v:count1, 1)<CR>'
endfor

" 每行只找第一个字面分隔符。用显示列宽处理制表符和宽字符，保留右侧原文。
function! s:Align(first, last, separator) abort
  if !s:Editable() || a:first == a:last
    return
  endif
  let separator = empty(a:separator) ? '=' : a:separator
  if separator =~# '^\s*$'
    return
  endif
  let rows = []
  let target = 0
  for lnum in range(a:first, a:last)
    let text = getline(lnum)
    let pos = stridx(text, separator)
    if pos <= 0
      continue
    endif
    let left = substitute(strpart(text, 0, pos), '\s\+$', '', '')
    if !empty(left)
      let width = strdisplaywidth(left)
      let target = max([target, width + 1])
      call add(rows, [lnum, width, left, strpart(text, pos)])
    endif
  endfor
  if len(rows) < 2
    return
  endif
  let view = winsaveview()
  try
    for [lnum, width, left, right] in rows
      let aligned = left . repeat(' ', target - width) . right
      if aligned !=# getline(lnum)
        call setline(lnum, aligned)
      endif
    endfor
  finally
    call winrestview(view)
  endtry
endfunction

command! -range -nargs=* VimAlign call <SID>Align(<line1>, <line2>, <q-args>)
xnoremap <leader>= :VimAlign<Space>

" 仅操作两端，避免覆盖寄存器或重写中间行。列索引按字节计算，右端不含在内。
let s:pairs = ['()', '[]', '{}', '<>', '""', "''", '``']
function! s:ReadPair() abort
  let key = getchar()
  if type(key) != type(0)
    return ''
  endif
  for pair in s:pairs
    if stridx(pair, nr2char(key)) >= 0
      return pair
    endif
  endfor
  return ''
endfunction

function! s:SetPair(first, left, last, right, remove, pair) abort
  let start = getline(a:first)
  let end = getline(a:last)
  let prefix = strpart(start, 0, a:left) . strpart(a:pair, 0, 1)
  let suffix = strpart(a:pair, 1) . strpart(end, a:right)
  if a:first == a:last
    let length = a:right - a:left - 2 * a:remove
    call setline(a:first, prefix . strpart(start, a:left + a:remove, length) . suffix)
  else
    call setline(a:first, prefix . strpart(start, a:left + a:remove))
    call setline(a:last, strpart(end, 0, a:right - a:remove) . suffix)
  endif
  call cursor(a:first, a:left + 1)
endfunction

function! s:Surround(type) abort
  if !s:Editable() || a:type ==# 'block' || a:type ==# "\<C-v>"
    return
  endif
  let visual = a:type ==# 'v' || a:type ==# 'V'
  let begin = visual ? "'<" : "'["
  let end = visual ? "'>" : "']"
  let first = line(begin)
  let last = line(end)
  if a:type ==# 'line' || a:type ==# 'V'
    let left = strlen(matchstr(getline(first), '^\s*'))
    let right = strlen(getline(last))
  else
    let left = col(begin) - 1
    let text = getline(last)
    let right = min([col(end) - 1, strlen(text)])
    if right < strlen(text) && !(visual && &selection ==# 'exclusive')
      let right = matchend(text, '.', right)
    endif
  endif
  let pair = s:ReadPair()
  if !empty(pair)
    call s:SetPair(first, left, last, right, 0, pair)
  endif
endfunction

" 用原生 a) / a" 等文本对象识别嵌套括号和转义引号，不删除引号外的空格。
function! s:ChangeSurround(delete) abort
  if !s:Editable()
    return
  endif
  let old = s:ReadPair()
  if empty(old)
    return
  endif
  let view = winsaveview()
  let selection = &selection
  let saved = [getpos("'<"), getpos("'>")]
  try
    set selection=inclusive
    execute 'normal! va' . old[1]
    let selected = getpos('v') !=# getpos('.')
    execute "normal! \<Esc>"
    if !selected
      return
    endif
    let first = line("'<")
    let last = line("'>")
    let left = col("'<") - 1
    let right = col("'>")
    if old[0] ==# old[1]
      let span = strpart(getline(first), left, right - left)
      let left += strlen(matchstr(span, '^\s*'))
      let right -= strlen(matchstr(span, '\s*$'))
    endif
  finally
    let &selection = selection
    call setpos("'<", saved[0])
    call setpos("'>", saved[1])
    call winrestview(view)
  endtry
  if getline(first)[left] !=# old[0] || getline(last)[right - 1] !=# old[1]
        \ || (first == last && right <= left + 1)
    return
  endif
  let pair = a:delete ? '' : s:ReadPair()
  if a:delete || !empty(pair)
    call s:SetPair(first, left, last, right, 1, pair)
  endif
endfunction

nnoremap <silent> ys :<C-u>set operatorfunc=<SID>Surround<CR>g@
nnoremap <silent> yss :<C-u>set operatorfunc=<SID>Surround<CR>g@_
xnoremap <silent> S :<C-u>call <SID>Surround(visualmode())<CR>
nnoremap <silent> cs :<C-u>call <SID>ChangeSurround(0)<CR>
nnoremap <silent> ds :<C-u>call <SID>ChangeSurround(1)<CR>

" 注释切换以文件类型的 commentstring 为准，支持行注释和单行块注释。
" 前缀去掉尾部空白、后缀去掉首部空白后，转义成可拼接的正则字面量。
function! s:CommentToken(text, trim) abort
  return escape(substitute(a:text, a:trim, '', ''), '\.*$^~[]')
endfunction

function! s:CommentStyle() abort
  let comment = &l:commentstring
  if empty(&l:filetype) || comment !~# '%s'
    return ['# ', '']
  endif
  let index = stridx(comment, '%s')
  let prefix = strpart(comment, 0, index)
  if empty(prefix)
    return ['# ', '']
  endif
  return [prefix, strpart(comment, index + 2)]
endfunction

" 前缀末尾空格按一个可选空格匹配，避免把 #include 误判为注释。
function! s:CommentStart(prefix) abort
  let pattern = s:CommentToken(a:prefix, '\s\+$')
  if a:prefix =~# '\s$'
    return pattern . '\%(\s\|$\)\@='
  endif
  return pattern
endfunction

" 选区全部为注释时取消注释，否则整体添加；空行保持原样。
function! s:ToggleComments(first, last) abort
  if !s:Editable()
    return
  endif
  let [prefix, suffix] = s:CommentStyle()
  let lines = getline(a:first, a:last)
  let tail = empty(suffix) ? '' : s:CommentToken(suffix, '^\s\+') . '\s*'
  " 由 Vim 的列表匹配找第一个非注释行，避免每行反复调用辅助函数和构造正则。
  let end = empty(suffix) ? '' : '\_.*' . tail . '$'
  let noncomment = '\C^\%(\s*$\|\s*\S\@=' . s:CommentStart(prefix) . end . '\)\@!'
  let commented = match(lines, noncomment) < 0
  if commented
    let body = empty(suffix) ? '\_.*' : '\_.\{-}'
    let pattern = '\C^\(\s*\)' . s:CommentToken(prefix, '\s\+$') . '\s\?\(' . body . '\)'
          \ . (empty(suffix) ? '' : '\s\?' . tail) . '$'
    let replacement = '\1\2'
  else
    let start = prefix . (prefix =~# '\s$' ? '' : ' ')
    let finish = empty(suffix) ? '' : (suffix =~# '^\s' ? '' : ' ') . suffix
    let pattern = '^\(\s*\)\(\S\_.*\)$'
    let replacement = '\1' . escape(start, '\&~') . '\2' . escape(finish, '\&~')
  endif
  let view = winsaveview()
  let search = @/
  " 按行调用原生 substitute：保留内嵌 NUL，不拼接全文，也不改写 :& 的替换记录。
  call map(lines, 'substitute(v:val, pattern, replacement, "")')
  call setline(a:first, lines)
  let @/ = search
  call winrestview(view)
endfunction

function! s:CommentOperator(type) abort
  call s:ToggleComments(line("'["), line("']"))
endfunction

nnoremap <silent> <leader>bD :call <SID>ClearBuffer()<CR>
xnoremap <silent> <leader>bD "_d
nnoremap <silent> <leader>bw :call <SID>TrimWhitespace()<CR>
nnoremap <silent> gc :<C-u>set operatorfunc=<SID>CommentOperator<CR>g@
nnoremap <silent> gcc :<C-u>call <SID>ToggleComments(line('.'), line('.') + v:count1 - 1)<CR>
xnoremap <silent> gc :<C-u>call <SID>ToggleComments(line("'<"), line("'>"))<CR>
