# opp - the Oberon pretty printer

This software is developed with the aid of AI.

opp reformats Oberon-2 modules written for
[poc](https://github.com/tkurtbond/peaseblossom) (the Peaseblossom Oberon
Compiler) or [voc](https://github.com/vishapoberon/compiler) (Vishap
Oberon), including both compilers' extensions to the language. It keeps
every comment, lays the code out within a maximum line length, and puts
statements one per line, packs short ones onto shared lines, or keeps the
author's own grouping. Before it writes anything it checks that its output
has exactly the tokens and comments of its input.

**Status: working.** opp formats files to standard output or in place,
and checks them with `--check`; every formatted text is checked against
its input before it is written. `opp.1` is the manual; `PLAN.md` has the
design, the decisions, and what may come later; `NEWS.md` says what each
release changed, and `RELEASE.md` how a release is made.

## Usage

```
opp [options] [file ...]
```

With no files, or `-`, opp reads standard input. Formatted text goes to
standard output, unless `--in-place`, `--output-dir` or `--check` is
given.

| Option | Meaning |
| --- | --- |
| `-w N`, `--width N` | maximum line length (default 80; 20..1000) |
| `-i N`, `--indent N` | columns per indentation level (default 2; 1..16) |
| `-1`, `--one-per-line` | every statement on its own line (the default) |
| `-p`, `--pack` | pack short statements and declarations onto shared lines |
| `-k`, `--keep-lines` | keep statements and declarations on shared lines where the source has them, while they fit |
| `--no-module-indent` | start a module's declarations at column 1; its statements stay indented |
| `--module-indent` | indent a module's declarations (the default; to undo a config file's `no-module-indent`) |
| `--case-bar WHAT` | a bar before a `CASE`'s first arm: `keep` it as written (default), `add` one, or `drop` it |
| `--paren-space WHAT` | a blank before the `(` of a call, a type guard or a procedure's parameters (`P (x)`): `keep` it as written (default), `add` one to every one, or `drop` it |
| `--cuddle-begin WHAT` | a body's first statement on `BEGIN`'s line (`BEGIN RETURN x`): `allow` it where the source has it (default), `force` it, or `disallow` it; only when all of that statement fits |
| `--cuddle-end WHAT` | `END` on that line too, when the whole body is on it (`BEGIN RETURN x END Get;`): `allow` (default), `force` or `disallow`, likewise; only when all of it fits |
| `--align WORDS` | what to line up, as words separated by commas: `const`, `type`, `var`, `field`, `init`, `comment`, `case`, `assign`, or `all`, for opp to line up; `no` before one (`nocomment`, `noall`) for one space; `keep` (default) or `drop` for the author's spaces elsewhere; later words win. With `-p` or `-k`, `const`, `type` and `var` put declarations that share lines in a grid of straight columns |
| `--in-place` | replace each file with its formatted text |
| `--output-dir DIR` | write each file's formatted text to `DIR/` under the file's own name; `DIR` must exist |
| `-c`, `--check` | write nothing; exit 1 and name each file that would change |
| `--tokens` | list each file's tokens and comments instead (a debugging aid) |
| `--damage N` | for opp's tests: spoil the formatted text (1 a token, 2 a comment, 3 the text after the module) so the safety check fails |
| `--config FILE` | read options from `FILE` instead of the config files |
| `--no-config` | read no config file |
| `-h`, `--help` | show the usage and exit |
| `--version` | show opp's version, as `opp 0.1.0`, and exit |

Exit status: 0 success; 1 a syntax error, an unreadable file, or (with
`--check`) a file that would change; 2 a command line or config file
mistake; 3 an internal error.

## Config files

Before the command line, opp reads options from config files: the user's,
`$XDG_CONFIG_HOME/opp/opp.conf` (or `~/.config/opp/opp.conf`), then the
current directory's, `.opp.conf`. Each line is an option as the command
line gives it, without its `--` if you like, its value after a space or
`=`. A flag, an option that takes no value, is its name alone, as `pack`
or `no-module-indent`; the option that undoes it (`module-indent`) turns
it off again. `#` starts a comment:

```
# ~/.config/opp/opp.conf
width = 100
pack
no-module-indent
align all,nocomment
```

A later setting wins over an earlier one: the directory's file over the
user's, and the command line over both. Only options that say how to
format may be in a config file; `--in-place`, `--output-dir`, `--check`,
`--tokens`, `--damage`, `--help` and `--version` may not. `--config FILE` reads `FILE` instead, and
`--no-config` reads none. A mistake in a config file is reported as
`file:line: message`, with exit status 2.

## VAX/VMS

opp also runs on VAX/VMS 5.5-2, built by poc, with the same options and
the same formatting; `VAX-VMS-PORT.md` is the plan and the record of the
port, and the manual's `VAX/VMS` section has the details. `OPP.EXE` is a
foreign command (`OPP :== $DISK$USER:[TOOLS]OPP.EXE`); opp lowercases
the options DCL turns into capitals, and expands wildcards itself.
`--in-place` writes a new version of each file and leaves the old one as
the backup. `--output-dir` takes a VMS directory, as `[.FORMATTED]`. The
config files are the one the logical name `OPP$CONFIG` names, or else
`SYS$LOGIN:OPP.CONF`, and `OPP.CONF` in the current directory. The exit
status is VMS's condition value, `SS$_NORMAL` for 0 and
`%X10000000 + 8 * n + 2` for `n`. `vms/OPP.HLP` is the text of a help
library, for `HELP OPP`.

opp comes to VMS as a kit, `OPP-KIT.COM` (`make -f vaxGNUmakefile kit`
writes it in `vax-kit/`; a release's is `OPP-x-y-z.COM`, unpacked with
`@[-]OPP-x-y-z`), a DCL procedure that unpacks itself. Copy it in
ASCII mode, then in an empty directory:

    $ @[-]OPP-KIT
    $ @BUILD
    $ @SETUP

`BUILD.COM` assembles and links `[.BIN]OPP.EXE` and makes the help
library, with MACRO, LINK and LIBRARY alone; poc need not be installed.
It shows each step's start, end and CPU time, and last the CPU and
elapsed time in all.
`SETUP.COM`, run in each process (from `LOGIN.COM`, say), defines the
command `OPP` and makes `HELP OPP` work. The kit's `README.TXT` says more.

## Building, testing and installing

opp is written in Oberon-2 and builds with either compiler. It needs
`ArgParser` 0.1.0 or later, from [oberon-argparser](https://github.com/tkurtbond/oberon-argparser)
(`~/Repos/Oberon/ArgParser`; its releases are on GitHub): `make install` there for voc, and
`make -f pocGNUmakefile install` there for poc.

```sh
make                 # build Opp with voc, in voc-build/
make test            # build, then run the fixtures in tests/
make corpus          # format poc, voc and other Oberon repos, and check it
make format          # format opp's own source with opp
make install         # copy Opp to ~/local/bin as vopp, and vopp.1 (.so opp.1) to ~/local/share/man/man1
make uninstall       # remove them (BINDIR and MANDIR to change the places)
make -f pocGNUmakefile test-poc   # build with poc instead, then run the fixtures
make -f pocGNUmakefile install    # copy poc's Opp to ~/local/bin as opp, opp.1 to ~/local/share/man/man1
make -f vaxGNUmakefile            # cross-compile for VAX/VMS, in vax-build/
make -f vaxGNUmakefile test-vax   # run the fixtures on a VAX/VMS guest
make -f vaxGNUmakefile kit        # write the VMS kit, vax-kit/OPP-KIT.COM
make -f vaxGNUmakefile check-kit  # write it, then unpack, build and use it on the guest
```

The VAX build needs poc's VAX runtime (the `peaseblossom-vax` package, or
`make install-vax` in poc's source) and writes MACRO-32 and a DCL
procedure, which build `OPP.EXE` on VMS. `test-vax` builds and runs it on
a VAX/VMS system through poc's `tools/vax-do` (`VAX_HOST`, `VAX_NETRC`;
`POC_SRC` is poc's source tree), as `check-kit` does the kit.

The voc build is installed as `vopp` (its man page `vopp.1` sources
`opp.1`, which the poc build installs) and the poc build as `opp`, so
both can be installed at once.

The voc build links dynamically, with `tools/voc-heap-gc-spill.c` (from
Peaseblossom) in place of voc's `Heap_GC`: without it, voc's garbage
collector can free objects still in use, and opp garbled or crashed on
large files.
