" Git hunk 导航与 LazyGit 入口；终端的启动与退出交给 terminal.vim。
function! s:Warn(message) abort
  echohl WarningMsg
  echom 'Vim Git: ' . a:message
  echohl None
endfunction

" Windows 直接传 argv，避免 cmd / PowerShell 的引号和重定向编码差异。
function! s:Git(args, ...) abort
  let args = ['git'] + a:args
  if !has('win32') || !has('job')
    let command = join(map(args, 'shellescape(v:val)'), ' ')
    let output = a:0 ? system(command, bufnr('%')) : system(command)
    return [v:shell_error, output]
  endif
  let output = tempname()
  let input = tempname()
  try
    let options = {'in_io': 'null', 'out_io': 'file', 'out_name': output, 'err_io': 'null'}
    if a:0
      call writefile(getline(1, '$'), input, &endofline ? 'S' : 'bS')
      let options.in_io = 'file'
      let options.in_name = input
    endif
    let job = job_start(args, options)
    let started = reltime()
    while job_status(job) ==# 'run'
      if str2nr(reltimestr(reltime(started))) >= 10
        call job_stop(job)
        return [-1, '']
      endif
      sleep 2m
    endwhile
    if job_status(job) ==# 'fail' || !filereadable(output)
      return [-1, '']
    endif
    return [job_info(job).exitval, join(readfile(output, 'b'), "\n")]
  finally
    call delete(output)
    if a:0
      call delete(input)
    endif
  endtry
endfunction

function! s:PathWithoutTrailingSlash(path) abort
  let path = VimLiteCleanPath(fnamemodify(a:path, ':p'))
  return has('win32') ? substitute(path, '\\', '/', 'g') : path
endfunction

function! s:GitRoot(file) abort
  let [status, output] = s:Git(['-C', fnamemodify(a:file, ':h'), 'rev-parse', '--show-toplevel'])
  if status != 0 || empty(output)
    return ''
  endif
  return s:PathWithoutTrailingSlash(substitute(output, '\r\?\n$', '', ''))
endfunction

function! s:RelativePath(root, file) abort
  let root = s:PathWithoutTrailingSlash(a:root)
  let file = s:PathWithoutTrailingSlash(a:file)
  let prefix = root =~# '/$' ? root : root . '/'
  let actual = strpart(file, 0, strlen(prefix))
  if has('win32') ? actual !=? prefix : actual !=# prefix
    return ''
  endif
  return strpart(file, strlen(prefix))
endfunction

function! s:IsTracked(root, relative) abort
  return s:Git(['-C', a:root, 'ls-files', '--error-unmatch', '--', a:relative])[0] == 0
endfunction

function! s:IsIgnored(root, relative) abort
  return s:Git(['-C', a:root, 'check-ignore', '-q', '--no-index', '--', a:relative])[0] == 0
endfunction

function! s:HasBufferText() abort
  return line('$') > 1 || getline(1) !=# ''
endfunction

function! s:UntrackedHunks() abort
  if !s:HasBufferText()
    return []
  endif
  return [{'start': 1, 'end': line('$')}]
endfunction

function! s:IndexHunks(root, relative, blob) abort
  let [index_status, index] = s:Git(['-C', a:root, 'show', a:blob])
  if index_status != 0
    call s:Warn('could not read the Git index for ' . a:relative)
    return v:null
  endif

  let index_file = tempname()
  try
    " 临时差异输入无需 fsync；真实文件保存仍保留 Vim 默认的持久化行为。
    call writefile(split(index, "\n", 1), index_file, 'bS')
    let [diff_status, output] = s:Git(['diff', '--no-index', '--no-ext-diff',
          \ '--unified=0', '--no-color', '--no-renames', '--', index_file, '-'], 1)
  finally
    call delete(index_file)
  endtry
  if diff_status < 0 || diff_status > 1
    call s:Warn('could not compare the current buffer with the Git index')
    return v:null
  endif

  let hunks = []
  for line in split(output, "\n")
    let parts = matchlist(line,
          \ '^@@ -\d\+\%([,]\d\+\)\? +\(\d\+\)\%([,]\(\d\+\)\)\? @@')
    if empty(parts)
      continue
    endif
    let start = str2nr(parts[1])
    let new_count = empty(parts[2]) ? 1 : str2nr(parts[2])
    call add(hunks, {'start': start, 'end': start + max([new_count - 1, 0])})
  endfor
  return hunks
endfunction

function! s:Hunks() abort
  if &buftype !=# '' || empty(bufname('%'))
    call s:Warn('current buffer has no file path')
    return []
  endif
  if !executable('git')
    call s:Warn('git requires git in PATH')
    return []
  endif

  let file = s:PathWithoutTrailingSlash(expand('%:p'))
  let root = s:GitRoot(file)
  if empty(root)
    call s:Warn('current file is not in a Git repository')
    return []
  endif
  let relative = s:RelativePath(root, file)
  if empty(relative)
    call s:Warn('could not determine the Git path for the current file')
    return []
  endif
  " 每次读取真实 index 对象 ID；同一秒内的 git add、切分支也立即使缓存失效。
  let [status, output] = s:Git(['-C', root, 'rev-parse', '--verify', ':' . relative])
  if !status && !empty(output)
    let blob = matchstr(output, '^\x\+')
    let key = [file, b:changedtick, blob, &endofline, &fileformat, &encoding]
    if get(b:, 'vimrc_lite_hunk_key', []) !=# key
      let hunks = s:IndexHunks(root, relative, blob)
      if type(hunks) != type([])
        return []
      endif
      let b:vimrc_lite_hunks = hunks
      let b:vimrc_lite_hunk_key = key
    endif
    return b:vimrc_lite_hunks
  endif
  if s:IsTracked(root, relative)
    call s:Warn('could not read the Git index for ' . relative)
    return []
  endif
  if s:IsIgnored(root, relative)
    return []
  endif
  return s:UntrackedHunks()
endfunction

function! s:NearestHunk(hunks, current, direction, wrap, line_count) abort
  if a:direction ==# 'next'
    let current = a:current
    let last = a:hunks[-1]
    if a:current == a:line_count && last.start == a:line_count + 1
      let current += 1
    endif
    if a:hunks[0].start > current
      return 0
    endif
    for index in reverse(range(len(a:hunks) - 1))
      if a:hunks[index].start <= current
        if index + 1 < len(a:hunks) && a:hunks[index + 1].start > current
          return index + 1
        endif
        return a:wrap ? 0 : -1
      endif
    endfor
    return 0
  endif

  if a:hunks[-1].end < a:current
    return len(a:hunks) - 1
  endif
  for index in range(len(a:hunks))
    if a:current <= max([a:hunks[index].end, 1])
      if index > 0 && max([a:hunks[index - 1].end, 1]) < a:current
        return index - 1
      endif
      return a:wrap ? len(a:hunks) - 1 : -1
    endif
  endfor
  return len(a:hunks) - 1
endfunction

function! s:FirstTextColumn(lnum) abort
  let column = match(getline(a:lnum), '\S')
  return column < 0 ? 1 : column + 1
endfunction

function! s:NavigateHunk(direction, count) abort
  if &diff
    execute 'normal! ' . a:count . (a:direction ==# 'next' ? ']c' : '[c')
    return
  endif

  let hunks = s:Hunks()
  if empty(hunks)
    call s:Warn('no Git hunks')
    return
  endif

  let target = line('.')
  let index = -1
  let line_count = max([line('$'), 1])
  for _ in range(a:count)
    let index = s:NearestHunk(hunks, target, a:direction, &wrapscan, line_count)
    if index < 0
      call s:Warn('no more Git hunks')
      return
    endif
    let target = a:direction ==# 'next' ? hunks[index].start : hunks[index].end
    let target = min([max([target, 1]), line_count])
  endfor

  normal! m'
  call cursor(target, s:FirstTextColumn(target))
  if &foldopen =~# 'search'
    silent! foldopen!
  endif
  echo 'Git hunk ' . (index + 1) . '/' . len(hunks)
endfunction

function! s:LazyGit() abort
  if !executable('lazygit')
    call s:Warn('LazyGit requires lazygit in PATH')
    return
  endif
  VimTerminal lazygit
endfunction

command! VimGit call <SID>LazyGit()

nnoremap <silent> ]c :<C-U>call <SID>NavigateHunk('next', v:count1)<CR>
nnoremap <silent> [c :<C-U>call <SID>NavigateHunk('prev', v:count1)<CR>
