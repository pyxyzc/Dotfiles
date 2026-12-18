"""Standalone Vim 8/9 checks for native Windows and Unix (no PTY or shell required)."""

import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
VIM = shutil.which(os.environ.get("VIM_TEST_BINARY", "vim"))


class PortableTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="vim portable ")
        self.addCleanup(temp.cleanup)
        self.work = Path(temp.name).resolve() / "project"
        (self.work / "src").mkdir(parents=True)
        (self.work / "CMakeLists.txt").touch()

    def vim(self, body, file="src/example.cpp", lsp=False, before=(), interactive=False,
            extra_env=None):
        report = self.work.parent / "report"
        report.unlink(missing_ok=True)
        script = self.work.parent / "checks.vim"
        script.write_text(
            "scriptencoding utf-8\nset nomore\ntry\n" + body + "\n"
            "catch\n  call add(v:errors, v:exception . ' at ' . v:throwpoint)\nendtry\n"
            "call writefile(v:errors, $VIM_TEST_REPORT)\nqa!\n", encoding="utf-8")
        config = os.environ.get("VIM_TEST_CONFIG", str(ROOT / ".vimrc"))
        env = dict(os.environ, XDG_STATE_HOME=str(self.work.parent / "state"), VIM_TEST_RC=config,
                   VIM_TEST_REPORT=str(report))
        env.update(extra_env or {})
        cmd = [VIM, "-Nu", config,
               "-i", "NONE", "-n", "-es", "--cmd", "let g:vimrc_lite_local_config=0",
               "--cmd", "let g:vimrc_lite_clipboard_yank=0",
               "--cmd", "let g:vimrc_lite_search_fzf=0",
               "--cmd", f"let g:vimrc_lite_lsp={int(lsp)}"]
        # Verbose Ex mode can block timers while feedkeys() waits in Insert mode.
        if not interactive:
            cmd.append("-V1")
        for setting in before:
            cmd.extend(["--cmd", setting])
        cmd.extend(["-S", str(script), file])
        proc = subprocess.run(cmd, env=env, cwd=self.work, capture_output=True, timeout=20)
        log = (proc.stdout + proc.stderr).decode("utf-8", "replace")
        self.assertTrue(report.exists(), log)
        self.assertEqual(report.read_text(encoding="utf-8"), "", log)
        self.assertEqual(proc.returncode, 0, log)

    def test_english_ui_preserves_unicode_text(self):
        self.vim(r'''
if has('multi_lang')
  call assert_equal('C', v:lang)
endif
if exists('+helplang')
  call assert_equal('en', &helplang)
endif
if exists('+langmenu')
  call assert_equal('en', &langmenu)
endif
call assert_equal('utf-8', &encoding)
call setline(1, ['中文内容', 'second line'])
call assert_match('written', execute('write'))
call assert_match('\<lines\?\>', execute('file'))
call assert_equal('中文内容', readfile(expand('%:p'))[0])
VimLspInfo
call assert_match('^LSP status', getline(1))
call assert_match('Active servers: None', join(getline(1, '$'), "\n"))
call assert_match('Diagnostics: Off', join(getline(1, '$'), "\n"))
call feedkeys('q', 'xt')
if exists('*maplist')
  VimKeys rename
  call assert_match('rename symbol', join(getline(1, '$'), "\n"))
  call feedkeys('q', 'xt')
  VimKeys Markdown
  call assert_match('Markdown outline', join(getline(1, '$'), "\n"))
  call feedkeys('q', 'xt')
endif
call assert_equal('中文内容', getline(1))
call cursor(2, 1)
VimMarkdownInsert table 2 2
call assert_equal('| Header | Header |', getline(3))
''', 'notes.md', extra_env={"LANG": "zh_CN.UTF-8", "LC_ALL": "zh_CN.UTF-8",
                          "LC_MESSAGES": "zh_CN.UTF-8", "LANGUAGE": "zh_CN"})

    def test_root_and_pin_across_command_line_starts(self):
        (self.work / "src/example.cpp").write_text("one\ntwo\nthree\n")
        self.vim(r'''
let root = VimLiteProjectRoot()
call assert_equal(resolve(getcwd()), root)
let b:vimrc_lite_project_root = getcwd()
call assert_equal(root, VimLiteProjectRoot())
let b:vimrc_lite_project_root = '..'
call assert_equal(root, VimLiteProjectRoot())
unlet b:vimrc_lite_project_root
if has('win32')
  call assert_true(VimLiteAbsolute('\\server\share\project'))
  call assert_true(VimLiteAbsolute('C:/work'))
  call assert_false(VimLiteAbsolute('C:relative'))
  call assert_equal('C:\', VimLiteCleanPath('C:\'))
endif
if v:version >= 802 && has('textprop') && exists('*listener_add')
  2VimPinToggle
endif
''')
        self.vim(r'''
if v:version >= 802 && has('textprop') && exists('*listener_add')
  VimPinNext
  call assert_equal(2, line('.'))
  call assert_notmatch('invalid pin', execute('messages'))
endif
''')

    @unittest.skipUnless(shutil.which("git"), "git required")
    def test_unwritten_hunk_with_special_path(self):
        file = "src/中文 & demo.cpp"
        (self.work / file).write_bytes(b"one\ntwo\nthree\n")
        for args in [["init", "-q"], ["add", "--", file]]:
            subprocess.run(["git", "-c", "core.autocrlf=false", *args], cwd=self.work,
                           check=True, capture_output=True)
        self.vim(r'''
call setline(2, 'edited')
call feedkeys(']c', 'xt')
call assert_equal(2, line('.'), execute('messages'))
call assert_equal('two', readfile(expand('%:p'))[1])
''', file)

    def test_move_and_surround(self):
        self.vim(r'''
let @/ = 'original search'
let @" = 'original yank'
call setline(1, ['one', '    two', '    three', 'four'])
call cursor(2, 5)
call feedkeys("]e", 'xt')
call assert_equal([3, 5], [line('.'), col('.')])
call feedkeys("\<A-Up>Vj]e\<Esc>", 'xt')
call assert_equal(['one', 'four', '    two', '    three'], getline(1, '$'))
call assert_equal([3, 4], [line("'<"), line("'>")])
call feedkeys("gv9[e[e\<Esc>", 'xt')
call assert_equal(['    two', '    three', 'one', 'four'], getline(1, '$'))
call assert_equal([1, 2], [line("'<"), line("'>")])
call assert_match('<C-W>j', maparg('<M-j>', 'n'))
for [before, keys, after] in [
      \ ['hello world', 'ysiw"', '"hello" world'],
      \ ['"hello" world', "cs\"'", "'hello' world"],
      \ ['hello (world)', 'wcs)]', 'hello [world]'],
      \ ['  你好 world', 'wviwS]', '  [你好] world'],
      \ ['  你好 world', 'yss}', '  {你好 world}'],
      \ ['(a(b)c)', 'lllds)', '(abc)'],
      \ ['"a\"b" x', 'llds"', 'a\"b x'],
      \ ['x = ""  ', '4lds"', 'x =   '],
      \ ['foo', "ysiw\<Esc>", 'foo'],
      \ ['foo', 'ds)', 'foo']]
  call setline(1, before)
  call cursor(1, 1)
  call feedkeys(keys, 'xt')
  call assert_equal(after, getline(1), keys)
endfor
call setline(1, ['a', 'b', 'c'])
let &undolevels = &undolevels
call feedkeys('ggVjS)', 'xt')
call assert_equal(['(a', 'b)'], getline(1, 2))
undo
call assert_equal(['a', 'b'], getline(1, 2))
call assert_equal('original search', @/)
call assert_equal('original yank', @")
''')

    def test_align_literal_selection_and_undo(self):
        self.vim(r'''
setlocal tabstop=4
let @/ = 'old search'
let @" = 'old yank'
let original = ['outside=0', "\tx  =1", '名字=2=3', 'plain', '   =4', 'y=5', 'outside=6']
call setline(1, original)
let &undolevels = &undolevels
call feedkeys("2GV6G =\<CR>", 'xt')
call assert_equal(['outside=0', "\tx =1", '名字  =2=3', 'plain', '   =4', 'y     =5',
      \ 'outside=6'], getline(1, '$'))
let tick = b:changedtick
2,6VimAlign =
call assert_equal(tick, b:changedtick)
undo
call assert_equal(original, getline(1, '$'))
for sep in ['=>', '.', '|', '→', '[']
  call setline(1, ['a' . sep . 'foo', 'ab' . sep . 'bar'])
  execute '1,2VimAlign ' . sep
  call assert_equal(['a  ' . sep . 'foo', 'ab ' . sep . 'bar'], getline(1, 2))
endfor
setlocal readonly
let tick = b:changedtick
%VimAlign =
call assert_equal(tick, b:changedtick)
call assert_equal('old search', @/)
call assert_equal('old yank', @")
''')

    def test_wall_trims_only_enabled_code_and_preserves_manual_trim(self):
        self.vim(r'''
call setline(1, ["code \t", "   next  "])
edit notes.md
call setline(1, 'hard break  ')
let @/ = 'search'
call feedkeys("\<C-s>", 'xt')
call assert_equal(['code', '   next'], readfile('src/example.cpp'))
call assert_equal(['hard break  '], readfile('notes.md'))
call assert_equal('search', @/)
edit src/example.cpp
for flag in ['disabled', 'large', 'binary', 'whitelist']
  let g:vimrc_lite_trim_on_save = flag !=# 'disabled'
  let b:vimrc_lite_large_file = flag ==# 'large'
  let &l:binary = flag ==# 'binary'
  let g:vimrc_lite_trim_filetypes = flag ==# 'whitelist' ? ['python'] : ['cpp']
  call setline(1, flag . '  ')
  write
  call assert_equal(flag . '  ', getline(1))
endfor
call feedkeys(' bw', 'xt')
call assert_equal('whitelist', getline(1))
''')

    def test_source_header_without_server(self):
        (self.work / "include").mkdir()
        (self.work / "include/example.hpp").touch()
        (self.work / "src/example.cpp").touch()
        self.vim(r'''
call setline(1, 'unsaved')
call feedkeys(' hh', 'xt')
call assert_equal('example.hpp', expand('%:t'))
VimSwitchSourceHeader
call assert_equal('example.cpp', expand('%:t'))
call assert_equal('unsaved', getline(1))
''')

    @unittest.skipUnless(os.environ.get("VIM_TEST_SERVERS") == "1", "optional real servers")
    def test_real_language_servers(self):
        (self.work / "src/example.cpp").write_text('#include "example.h"\nint foo(){return 1;}\n')
        (self.work / "src/example.h").write_text("int foo();\n")
        (self.work / "src/example.py").write_text("def foo(): pass\nfoo()\n")
        start = r'''
call lsp#enable()
for attempt in range(250)
  if !empty(maparg('gd', 'n')) | break | endif
  sleep 20m
endfor
call assert_equal('<Plug>(lsp-definition)', maparg('gd', 'n'), execute('VimLspStatus'))
'''
        self.vim(start + r'''
call assert_true(lsp#is_server_running('clangd'))
VimSwitchSourceHeader
for attempt in range(250)
  if expand('%:e') ==# 'h' | break | endif
  sleep 20m
endfor
call assert_equal('example.h', expand('%:t'), execute('messages'))
''', lsp=True)
        self.vim(start + r'''
call assert_true(lsp#is_server_running('pyright'))
call cursor(2, 1)
VimLspDefinition
for attempt in range(250)
  if line('.') == 1 | break | endif
  sleep 20m
endfor
call assert_equal(1, line('.'), execute('messages'))
''', "src/example.py", lsp=True)

    def test_member_completion_and_fallback(self):
        log = self.work / "requests.jsonl"
        config = self.work / "responses.json"
        config.write_text(json.dumps({
            "capabilities": {"completionProvider": {"triggerCharacters": ["."]}},
            "results": {"textDocument/completion": [{"label": "member"}, {"label": "second"}]},
        }))
        command = [sys.executable, str(ROOT / "tests/mock_lsp.py"), "--log", str(log),
                   "--target", str(self.work / "src/test.py"), "--response-config", str(config)]
        self.vim(r'''
if has('patch-8.0.1493') && exists('*complete_info')
  call lsp#enable()
  for attempt in range(250)
    if &omnifunc ==# 'lsp#complete' | break | endif
    sleep 20m
  endfor
  call assert_equal('lsp#complete', &omnifunc, execute('VimLspStatus'))
  function! Inspect(timer) abort
    let g:ticks += 1
    if pumvisible() || g:ticks > g:limit
      call timer_stop(a:timer)
      let g:words = map(complete_info(['items']).items, 'v:val.word')
      let g:owner = get(b:, 'vimrc_lite_completion_owner', '')
      call feedkeys("\<Esc>", 't')
    endif
  endfunction
  function! TypeAfter(text, keys, wait) abort
    call setline(1, [a:text, 'ordinaryword'])
    call cursor(1, 1)
    let g:ticks = 0
    let g:limit = a:wait
    call timer_start(10, function('Inspect'), {'repeat': -1})
    call feedkeys('A' . a:keys, 'xt!')
    sleep 30m
  endfunction
  let g:vimrc_lite_completion_max = 1
  call TypeAfter('变量', '.', 150)
  call assert_equal(['member'], g:words, execute('messages'))
  call assert_equal('lsp', g:owner)
  call assert_equal('变量.', getline(1))
  call TypeAfter('3', '.', 15)
  call assert_equal([], g:words)
  call TypeAfter('# value', '.', 15)
  call assert_equal([], g:words)
  call TypeAfter('obj', '.or', 100)
  call assert_equal(['ordinaryword'], g:words)
  call assert_notequal('lsp', g:owner)
  let b:vimrc_lite_lsp_auto_completion = 0
  call TypeAfter('obj', '.', 15)
  call assert_equal([], g:words)
  call TypeAfter('obj.', "\<C-x>\<C-o>", 150)
  call assert_equal(['member', 'second'], sort(g:words))
endif
''', 'src/test.py', lsp=True, interactive=True,
                 before=['let g:vimrc_lite_lsp_pyright_cmd = ' + json.dumps(command)])
        if log.exists():
            requests = [json.loads(line) for line in log.read_text(encoding="utf-8").splitlines()]
            params = [r["params"] for r in requests if r.get("method") == "textDocument/completion"]
            self.assertEqual(len(params), 2)
            self.assertEqual(params[0]["context"], {"triggerKind": 2, "triggerCharacter": "."})
            self.assertEqual(params[0]["position"], {"line": 0, "character": 3})
            self.assertEqual(params[1]["context"]["triggerKind"], 1)

    def test_optional_services_offline(self):
        self.vim(r'''
let g:vimrc_lite_lsp_rust_analyzer_cmd = ['missing-vim-rust-analyzer']
let g:vimrc_lite_lsp_marksman_cmd = []
let g:vimrc_lite_lsp_taplo_cmd = 'bad-command'
source $VIM_TEST_RC
call lsp#enable()
let status = execute('VimLspStatus')
call assert_match('rust-analyzer: missing executable', status)
call assert_match('marksman: disabled', status)
call assert_match('taplo: invalid command', status)
for [file, ft] in [['main.rs', 'rust'], ['notes.md', 'markdown'], ['Cargo.toml', 'toml']]
  execute 'edit ' . file
  call assert_equal(ft, &filetype)
  call assert_equal([], lsp#get_allowed_servers())
  call assert_equal('', maparg('gd', 'n'))
  call assert_notequal('lsp#complete', &omnifunc)
endfor
''', "src/readme.txt", lsp=True)

    def test_large_files_skip_optional_servers(self):
        for file in ("main.rs", "notes.md", "Cargo.toml"):
            (self.work / file).write_text("example\n")
        self.vim(r'''
let g:vimrc_lite_large_file_bytes = 1
call lsp#enable()
for file in ['main.rs', 'notes.md', 'Cargo.toml']
  execute 'edit ' . file
  call assert_equal(1, b:vimrc_lite_large_file)
  call assert_equal('text', &filetype)
  call assert_equal([], lsp#get_allowed_servers())
  call assert_notequal('lsp#complete', &omnifunc)
endfor
call assert_equal([], filter(lsp#get_server_names(), 'lsp#is_server_running(v:val)'))
''', "src/readme.txt", lsp=True)

    @unittest.skipUnless(os.environ.get("VIM_TEST_SERVERS") == "1", "optional real servers")
    def test_rust_markdown_toml_servers(self):
        for name, ft, file, marker in [
                ("rust-analyzer", "rust", "src/main.rs", "Cargo.toml"),
                ("marksman", "markdown", "src/notes.md", ".marksman.toml"),
                ("taplo", "toml", "src/config.toml", "taplo.toml")]:
            with self.subTest(name=name):
                if not shutil.which(name):
                    self.skipTest(f"{name} missing")
                (self.work / marker).touch()
                (self.work / file).touch()
                if ft == "rust":
                    (self.work / marker).write_text('[package]\nname="example"\nversion="0.1.0"\n')
                    (self.work / file).write_text("fn main() {}\n")
                self.vim(f"let server = '{name}'\ncall assert_equal('{ft}', &filetype)\n" + r'''
call lsp#enable()
for attempt in range(300)
  if &omnifunc ==# 'lsp#complete' | break | endif
  sleep 20m
endfor
call assert_equal([server], lsp#get_allowed_servers(), execute('VimLspStatus'))
call assert_equal([server], filter(lsp#get_server_names(), 'lsp#is_server_running(v:val)'))
call assert_equal('lsp#complete', &omnifunc, execute('messages'))
let info = lsp#get_server_info(server)
if server ==# 'taplo'
  call assert_equal([], info.workspace_config.evenBetterToml.schema.catalogs)
elseif server ==# 'rust-analyzer' && empty($CARGO_NET_OFFLINE)
  call assert_equal('true', info.env.CARGO_NET_OFFLINE)
endif
call assert_equal(resolve(getcwd()), VimLiteProjectRoot())
call assert_equal(resolve(getcwd()), VimLiteCleanPath(lsp#utils#uri_to_path(
      \ lsp#get_server_root_uri(server))))
source $VIM_TEST_RC
call assert_equal([server], lsp#get_allowed_servers())
''', file, lsp=True)

    def test_search_without_external_programs(self):
        (self.work / "src/other file.c").write_text("one\nhello world\n")
        self.vim(r'''
let $PATH = ''
let origin = bufnr('%')
let saved = &l:path
call feedkeys(" ffother file.c\<CR>", 'xt')
call assert_equal('other file.c', expand('%:t'))
call assert_equal(saved, getbufvar(origin, '&l:path'))
call feedkeys(" fphello world\<CR>", 'xt')
call assert_equal('qf', &filetype)
call assert_equal(2, getqflist()[0].lnum)
''')

    @unittest.skipUnless(shutil.which("rg"), "ripgrep required")
    def test_async_search_literal_and_cancellation(self):
        (self.work / "src/other file.c").write_text("one\na+b[0]\naab0\n")
        self.vim(r'''
call setline(1, 'a+b[0]')
let @z = 'keep'
VimSearch aab0
VimSearchStop
call feedkeys("gg0v$ fw", 'xt')
for attempt in range(250)
  if &filetype ==# 'qf' | break | endif
  sleep 10m
endfor
call assert_equal('qf', &filetype, execute('messages'))
call assert_equal('keep', @z)
let entries = getqflist()
call assert_equal(1, len(entries))
call assert_equal([2, 1, 'a+b[0]'], [entries[0].lnum, entries[0].col, entries[0].text])
call assert_equal('other file.c', fnamemodify(bufname(entries[0].bufnr), ':t'))
''')


if __name__ == "__main__":
    unittest.main(verbosity=2)
