" 按需展示快捷键和环境状态，不运行版本探测进程或项目任务。
unlet! s:labels

function! s:Show(title, hint, lines) abort
  botright new
  execute 'resize ' . min([18, max([6, &lines * 2 / 5])])
  setlocal buftype=nofile bufhidden=wipe nobuflisted noswapfile noundofile
  setlocal filetype=vimlitepanel
  call VimLitePanel(a:title, '/: search  q: close')
  call setline(1, ['  ' . a:title, '  ' . a:hint, '']
        \ + map(copy(a:lines), '''  '' . v:val'))
  syntax match VimLiteTitle /\%1l.*/
  syntax match VimLiteMuted /\%2l.*/
  syntax match VimLiteMuted /source=.*/
  syntax match VimLiteOk /\[ok\]/
  syntax match VimLiteWarning /\[missing\]/
  highlight default link VimLiteOk String
  highlight default link VimLiteWarning WarningMsg
  setlocal nomodifiable nowrap
  nnoremap <silent><buffer> q :close<CR>
endfunction

function! s:KeyLabels() abort
  if exists('s:labels')
    return
  endif
  let s:labels = {
        \ 'VimFind': 'find files',
        \ 'VimSearch': 'search project',
        \ 'VimSearchWord': 'search current word',
        \ 'VimSearchSelection': 'search selection',
        \ 'VimSwitchSourceHeader': 'switch source and header',
        \ 'VimRecent': 'recent files',
        \ 'VimPinToggle': 'toggle pin',
        \ 'VimPinClear': 'clear pin',
        \ 'VimPinClearFile': 'clear pins in file',
        \ 'VimPinClearProject': 'clear pins in project',
        \ 'VimPinNext': 'next pin',
        \ 'VimPinPrev': 'previous pin',
        \ 'VimLspRename': 'rename symbol',
        \ 'VimLspCodeAction': 'code action',
        \ 'VimLspFormat': 'format',
        \ 'VimLspSymbols': 'document symbols',
        \ 'VimLspDiagnostics': 'toggle diagnostics',
        \ 'VimLspDiagnosticDetails': 'line diagnostics',
        \ 'VimLspDiagnosticList': 'file diagnostics',
        \ 'VimLspDeclaration': 'go to declaration',
        \ 'VimLspTypeDefinition': 'go to type definition',
        \ 'VimLspImplementation': 'go to implementation',
        \ 'VimLspWorkspaceSymbols': 'workspace symbols',
        \ 'VimLspSignature': 'signature help',
        \ 'VimLspInfo': 'language server info',
        \ 'VimTask': 'run project task',
        \ 'VimTaskStop': 'stop task',
        \ 'VimTaskStatus': 'task status',
        \ 'VimTaskOutput': 'task output',
        \ 'VimTerminal': 'new terminal',
        \ 'VimTerminalToggle': 'toggle terminal',
        \ 'VimSessionSave': 'save session',
        \ 'VimSessionLoad': 'restore session',
        \ 'VimHealth': 'health check',
        \ 'VimKeys': 'show keymaps',
        \ 'VimGit': 'open LazyGit',
        \ 'VimCopyPath': 'copy file path',
        \ 'VimCopyContent': 'copy file contents',
        \ 'VimMarkdownRender': 'Markdown reading view',
        \ 'VimMarkdownOutline': 'Markdown outline',
        \ 'VimMarkdownTask': 'toggle Markdown task',
        \ 'VimMarkdownTable': 'align Markdown table',
        \ 'VimMarkdownInsert': 'insert Markdown template',
        \ 'VimMarkdownToc': 'update Markdown table of contents',
        \ 'VimMarkdownLink': 'follow Markdown link',
        \ 'VimMarkdownFocus': 'toggle Markdown focus mode',
        \ 'VimMarkdownFold': 'fold Markdown section',
        \ 'VimMarkdownPreview': 'preview Markdown offline',
        \ 'VimMarkdownStop': 'stop Markdown preview',
        \ 'VimMarkdownHelp': 'Markdown help',
        \ 'wall': 'save all',
        \ }
  let s:key_labels = {'af': 'entire function', 'if': 'function body',
        \ 'ac': 'entire class', 'ic': 'class body',
        \ 'ab': 'entire block', 'ib': 'block body',
        \ 'gd': 'go to definition', 'gr': 'show references',
        \ 'K': 'show documentation', 'gc': 'toggle comment',
        \ '[e': 'move lines up', ']e': 'move lines down',
        \ '<M-Up>': 'move lines up', '<M-Down>': 'move lines down',
        \ 'ys': 'surround motion', 'yss': 'surround line',
        \ 'S': 'surround selection', 'cs': 'change surround',
        \ 'ds': 'delete surround',
        \ 'gcc': 'toggle line comment', '<C-W>': 'close buffer',
        \ ' =': 'align by separator',
        \ 'H': 'previous buffer', 'L': 'next buffer',
        \ '[c': 'previous Git hunk', ']c': 'next Git hunk',
        \ '[q': 'previous quickfix result', ']q': 'next quickfix result',
        \ '[d': 'previous diagnostic', ']d': 'next diagnostic',
        \ '[h': 'previous Markdown heading',
        \ ']h': 'next Markdown heading',
        \ ' e': 'toggle file tree', ' bn': 'new buffer',
        \ ' bp': 'select buffer', ' bD': 'clear buffer or selection',
        \ ' bw': 'trim whitespace', ' fh': 'clear search highlighting',
        \ ' ca': 'code action', ' cf': 'format',
        \ ' xQ': 'quickfix list', ' xL': 'location list',
        \ ' v': 'vertical split', ' q': 'close window',
        \ ' an': 'new tab', ' aN': 'duplicate tab',
        \ ' ah': 'move tab left', ' al': 'move tab right',
        \ ' ao': 'close other tabs',
        \ ' nh': 'show messages', 'q': 'close panel (macro recording disabled)',
        \ '<C-H>': 'focus left', '<C-J>': 'focus down',
        \ '<C-K>': 'focus up', '<C-L>': 'focus right',
        \ }
  let s:tree_labels = {'Create': 'create file or directory', 'Rename': 'rename',
        \ 'Delete': 'delete', 'Copy': 'copy', 'Cut': 'cut',
        \ 'Paste': 'paste', 'YankName': 'copy file name',
        \ 'YankPath': 'copy relative path', 'Refresh': 'refresh tree',
        \ 'Hidden': 'toggle hidden files', 'FocusRight': 'focus right'}
endfunction

function! s:KeyDescription(mapping) abort
  call s:KeyLabels()
  let command = matchstr(a:mapping.rhs, '\<\%(Vim[A-Za-z]*\|wall\)\>')
  let key = get(a:mapping, 'lhsraw', a:mapping.lhs)
  let description = get(s:key_labels, key, get(s:key_labels, a:mapping.lhs,
        \ get(s:labels, command, a:mapping.rhs)))
  if key =~# '^ [1-9]$'
    let description = 'switch to buffer ' . key[1]
  endif
  if get(a:mapping, 'buffer', 0) && &filetype ==# 'netrw'
    let action = matchstr(a:mapping.rhs, '_\zs[A-Za-z]\+\ze'')')
    let description = get(s:tree_labels, action, a:mapping.rhs)
  endif
  return description
endfunction

function! s:Keys(query) abort
  let rows = []
  let sources = {}
  for script in split(execute('scriptnames'), "\n")
    let number = matchstr(script, '^\s*\zs\d\+')
    let sources[number] = substitute(script, '^\s*\d\+:\s*', '', '')
  endfor
  if exists('*maplist')
    for mapping in maplist()
      if mapping.lhs =~? '^<Plug>' || mapping.rhs =~# '^<Plug>'
            \ && index(['gd', 'gr', 'K'], mapping.lhs) < 0
        continue
      endif
      let description = s:KeyDescription(mapping)
      let key = substitute(mapping.lhs, '^ ', '<Space>', '')
      let mode = mapping.mode ==# ' ' ? 'n' : mapping.mode[0]
      let effective = maparg(mapping.lhs, mode, 0, 1)
      let local = get(mapping, 'buffer', 0)
      let active = !empty(effective) && get(effective, 'buffer', 0) == local
      let source = get(sources, string(get(mapping, 'sid', 0)), '(interactive)')
      let source = fnamemodify(source, ':~') . ':' . get(mapping, 'lnum', 0)
      let row = printf('%-4s %-22s [%s %s] %s source=%s', mapping.mode, key,
            \ local ? 'buffer' : 'global', active ? 'active' : 'overridden', description, source)
      if empty(a:query) || stridx(tolower(row), tolower(a:query)) >= 0
        call add(rows, row)
      endif
    endfor
    call sort(rows)
  else
    let rows = split(execute('verbose map') . "\n" . execute('verbose tmap'), "\n")
    call filter(rows, 'empty(a:query) || stridx(tolower(v:val), tolower(a:query)) >= 0')
  endif
  call s:Show('Keymaps', ':VimKeys [query]', empty(rows) ? ['No matching mappings.'] : rows)
endfunction

function! s:Health() abort
  let lines = ['Vim: ' . matchstr(execute('version'), 'VIM[^\n]*'),
        \ 'Project: ' . VimLiteProjectRoot(), '']
  call add(lines, 'Search root: ' . VimLiteProjectRoot({'purpose': 'search'}))
  call add(lines, 'Tasks root: ' . VimLiteProjectRoot({'purpose': 'tasks'}))
  for feature in ['terminal', 'job', 'channel', 'timers', 'clipboard', 'persistent_undo']
    call add(lines, (has(feature) ? '[ok] ' : '[missing] ') . '+' . feature)
  endfor
  call add(lines, '')
  let programs = {}
  for name in ['bash', 'fd', 'fdfind', 'rg', 'fzf', 'gawk', 'lazygit']
    let programs[name] = name ==# 'bash' && exists('*VimLiteSearchBash')
          \ ? VimLiteSearchBash() : exepath(name)
    call add(lines, (empty(programs[name]) ? '[missing] ' : '[ok] ') . name
          \ . (empty(programs[name]) ? '' : ' -> ' . programs[name]))
  endfor
  if exists('*VimLiteSearchBackend')
    let backend = VimLiteSearchBackend('grep')
    call add(lines, 'File search: ' . (VimLiteSearchBackend('files') ==# 'fzf'
          \ ? 'fd + fzf' : ':find'))
    call add(lines, 'Text search: ' . (backend ==# 'fzf' ? 'rg + fzf'
          \ : backend ==# 'rg' ? 'rg + quickfix' : ':vimgrep'))
  endif
  call add(lines, 'fzf compatibility: requires 0.29.0+; checked when search opens')
  call add(lines, 'Clipboard: ' . (get(g:, 'vimrc_lite_osc52',
        \ !empty($SSH_CONNECTION) || !empty($SSH_TTY)) ? 'OSC 52' : has('clipboard')
        \ ? 'local clipboard' : 'unnamed register fallback'))
  call add(lines, 'Undo: ' . (exists('+undofile') && &undofile ? &undodir : 'disabled'))
  call add(lines, 'Markdown: ' . (get(g:, 'vimrc_lite_markdown', 1)
        \ ? 'native highlighting and writing tools' : 'disabled'))
  let python = exepath('python3')
  call add(lines, 'Markdown preview: ' . (empty(python) ? 'missing optional python3' : python))
  call add(lines, 'Pins: ' . (v:version >= 802 && has('textprop')
        \ && exists('*listener_add') && exists('*prop_find')
        \ && exists('*json_encode') && exists('*sha256') && exists('*timer_start')
        \ ? 'persistent line pins available' : 'requires Vim 8.2/9 with +textprop/listeners'))
  if exists('g:vimrc_lite_undo_error') && !&undofile
    call add(lines, 'Undo error: ' . g:vimrc_lite_undo_error)
  endif
  let tasks = VimLiteProjectRoot({'purpose': 'tasks'}) . '/.vim-lite-tasks.json'
  call add(lines, 'Tasks: ' . (filereadable(tasks) ? tasks : 'no project task file'))
  if exists(':VimLspStatus')
    let lines += [''] + split(execute('VimLspStatus'), "\n")
  endif
  call s:Show('Health', 'Environment and project tools', lines)
endfunction

command! -nargs=* VimKeys call <SID>Keys(<q-args>)
command! VimHealth call <SID>Health()
