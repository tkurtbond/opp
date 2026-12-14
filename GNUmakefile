VOC=voc
VOCFLAGS=-f
VOCMAIN=-m
CC ?= cc

# voc builds in voc-build/, where the sources are symlinked, so that what
# it writes - each module's .sym, .c, .h and .o, and the programs - lands
# there and not next to the sources.
BUILDDIR = voc-build

# Modules shared between repos, ArgParser.Mod, ArgParserHost.Mod and
# Err.Mod (all installed
# by the ArgParser repo), are in the directories in VOC_OBERON_MODULES
# (separated by colons), not here.  make finds them through vpath and
# symlinks them into voc-build/ too, where voc writes their .sym, .c, .h
# and .o files, next to the programs that import them.  A .Mod here
# overrides one there.
VOC_OBERON_MODULES ?= /usr/local/sw/versions/oberon/voc/include/
vpath %.Mod $(VOC_OBERON_MODULES)

# Only building needs the shared modules, so clean and uninstall don't
# check for them.
SHARED_MODULES = ArgParser.Mod ArgParserHost.Mod Err.Mod
ifneq ($(if $(MAKECMDGOALS),$(filter-out clean uninstall,$(MAKECMDGOALS)),all),)
$(foreach m,$(SHARED_MODULES),$(if $(wildcard $(addsuffix /$(m),$(subst :, ,$(VOC_OBERON_MODULES)))),,$(error $(m) is not in VOC_OBERON_MODULES ($(VOC_OBERON_MODULES)); run make install in ~/Repos/Oberon/ArgParser)))
endif

PROGRAMS=Opp OppDocTest

# make install copies Opp to BINDIR, under the name vopp, so it doesn't
# collide with poc's opp (pocGNUmakefile),
BINDIR ?= $(HOME)/local/bin
# and to MANDIR a man page vopp.1 that sources opp.1, poc's install's.
MANDIR ?= $(HOME)/local/share/man/man1

# voc's collector misses a pointer held only in a callee-saved register
# (vishap-bugs 14), which garbled or crashed opp on large files. As
# Peaseblossom's Stage 0 does, the programs are linked with a Heap_GC that
# stores those registers on the stack and then calls libvoc's: voc adds
# LDFLAGS to its link command, ahead of libvoc, and dlsym is in libdl on
# Linux. That needs a dynamic link, so VOCMAIN is -m, not -M, and the
# programs need voc's libvoc-O2.so to run (found without LD_LIBRARY_PATH on
# Linux, as voc links it). A make run under this one (tools/set-version's)
# inherits the exported LDFLAGS, so they are taken out of it before they
# are put first, or the link would define Heap_GC twice.
SPILL = $(BUILDDIR)/voc-heap-gc-spill.o
SPILL_LIBS = $(if $(filter Linux,$(shell uname -s)),-ldl)
export LDFLAGS := $(abspath $(SPILL)) $(SPILL_LIBS) \
  $(filter-out $(abspath $(SPILL)) $(SPILL_LIBS),$(LDFLAGS))

.PHONY: corpus format all clean test test-verbose install uninstall set-version \
  dist distcheck dist-sign

# Keep the symlinks to the sources instead of deleting them as intermediates.
.SECONDARY:

# opp's version, Opp.Mod's constant version, and what make dist writes
# for it in DISTDIR (RELEASE.md): the tarball and the VMS kit, whose name
# has the version's periods made hyphens, as a VMS name must.
OPP_VERSION := $(shell sed -n 's/^  version = "\([0-9.]*\)";$$/\1/p' Opp.Mod)
DISTDIR = dist
DISTNAME = opp-$(OPP_VERSION)
DISTKIT = OPP-$(subst .,-,$(OPP_VERSION)).COM

all: $(addprefix $(BUILDDIR)/,$(PROGRAMS))

# Opp parses its command line with ArgParser, so it needs its symbol file
# (built along with ArgParser.o) and is rebuilt when it changes.
$(BUILDDIR)/Opp: $(BUILDDIR)/ArgParser.o

# ArgParser writes its errors to standard error with Err, and finds the
# width of the terminal with ArgParserHost.
$(BUILDDIR)/ArgParser.o: $(BUILDDIR)/Err.o $(BUILDDIR)/ArgParserHost.o

# opp's own modules, each built before the modules that import it.
$(BUILDDIR)/Opp: $(addprefix $(BUILDDIR)/,Err.o OppText.o OppScanner.o OppDoc.o \
  OppFormat.o OppCheck.o OppHost.o)

$(BUILDDIR)/OppFormat.o: $(addprefix $(BUILDDIR)/,OppText.o OppScanner.o OppDoc.o)

$(BUILDDIR)/OppCheck.o: $(addprefix $(BUILDDIR)/,OppText.o OppScanner.o)

$(BUILDDIR)/OppScanner.o: $(BUILDDIR)/OppText.o

$(BUILDDIR)/OppHost.o: $(BUILDDIR)/OppText.o

# OppDocTest checks the layout engine, OppDoc.
$(BUILDDIR)/OppDocTest: $(addprefix $(BUILDDIR)/,OppText.o OppDoc.o)

$(BUILDDIR)/OppDoc.o: $(BUILDDIR)/OppText.o

$(BUILDDIR):
	mkdir -p $@

$(BUILDDIR)/%.Mod: %.Mod | $(BUILDDIR)
	ln -sf $(abspath $<) $@

$(addprefix $(BUILDDIR)/,$(PROGRAMS)): $(BUILDDIR)/%: $(BUILDDIR)/%.Mod $(SPILL)
	cd $(BUILDDIR) && $(VOC) $(VOCFLAGS) $(VOCMAIN) $*.Mod
	@nm $@ | grep -q ' T Heap_GC$$' || { echo "$@ was linked without $(SPILL)'s Heap_GC" >&2; rm -f $@; exit 1; }

$(SPILL): tools/voc-heap-gc-spill.c | $(BUILDDIR)
	$(CC) -fPIC -c $< -o $@

$(BUILDDIR)/%.o: $(BUILDDIR)/%.Mod
	cd $(BUILDDIR) && $(VOC) $(VOCFLAGS) -s $*.Mod


# Run the fixtures in tests/ against the programs and report how
# many passed and failed.  See tests/run-tests.sh for the fixture format.
test: all
	BINDIR=$(BUILDDIR) ./tests/run-tests.sh
	BINDIR=$(BUILDDIR) ./tests/in-place.sh

# Like test, but announces each test and its outcome as it goes.
test-verbose: all
	BINDIR=$(BUILDDIR) ./tests/run-tests.sh -v

# The bodies of real Oberon that make corpus formats: poc, voc, the
# other Oberon repos, and opp itself (its source and its tests'
# inputs).  A directory that does not exist is skipped.
OBERON_REPOS ?= $(HOME)/Repos/Oberon
VOC_SOURCE ?= /usr/local/sw/src/lang/Oberon/vishap/compiler
CORPUS_DIRS ?= $(OBERON_REPOS)/Peaseblossom \
  $(VOC_SOURCE) $(OBERON_REPOS)/ArgParser $(OBERON_REPOS)/Ropes \
  $(OBERON_REPOS)/oberon-tools $(OBERON_REPOS)/polibfyaml \
  $(OBERON_REPOS)/pofltk $(OBERON_REPOS)/oberon-experiments $(CURDIR)

# Format every module in CORPUS_DIRS in all three modes at widths 60, 80
# and 120, checking that opp succeeds and is idempotent, and reporting the
# lines still too long.  See tools/corpus.py.
corpus: $(BUILDDIR)/Opp
	python3 -I tools/corpus.py $(BUILDDIR)/Opp tools/corpus-known-errors $(CORPUS_DIRS)

# Format opp's own source with opp, in the style tests/opp-own-source.test
# checks.
OPP_SOURCES = Opp.Mod OppCheck.Mod OppDoc.Mod OppDocTest.Mod OppFormat.Mod \
  OppHost.Mod OppScanner.Mod OppText.Mod vms/OppHost.Mod
format: $(BUILDDIR)/Opp
	$(BUILDDIR)/Opp --no-config --in-place -k --no-module-indent $(OPP_SOURCES)

# Set opp's version everywhere it is written, for a release: make
# set-version VERSION=x.y.z (tools/set-version, RELEASE.md).
set-version:
	$(if $(VERSION),,$(error make set-version needs VERSION=x.y.z))
	tools/set-version $(VERSION)

# make dist writes $(DISTDIR)/$(DISTNAME).tar.gz, what git tracks at HEAD
# under $(DISTNAME)/, and the VMS kit $(DISTDIR)/$(DISTKIT), each with its
# .sha256. It refuses a working tree that differs from HEAD, the version
# 0.0.0, a NEWS.md without a dated section for the version, and a tag
# v$(OPP_VERSION) on another commit. Each run writes a new tarball (tar and
# gzip record times), so make one, check it, sign it and publish that one.
dist:
	@test -n "$(OPP_VERSION)" || \
	  { echo "dist: Opp.Mod has no version" >&2; exit 1; }
	@test "$(OPP_VERSION)" != 0.0.0 || \
	  { echo "dist: the version is 0.0.0; make set-version first" >&2; exit 1; }
	@test -z "$$(git status --porcelain)" || \
	  { echo "dist: the working tree differs from HEAD" >&2; exit 1; }
	@grep -q '^## $(OPP_VERSION) ([0-9-]*)$$' NEWS.md || \
	  { echo "dist: NEWS.md has no dated section for $(OPP_VERSION)" >&2; exit 1; }
	@if t=$$(git rev-parse -q --verify 'refs/tags/v$(OPP_VERSION)^{commit}'); then \
	  test "$$t" = "$$(git rev-parse HEAD)" || \
	  { echo "dist: v$(OPP_VERSION) is a tag on another commit" >&2; exit 1; }; fi
	install -d $(DISTDIR)
	git archive --format=tar.gz --prefix=$(DISTNAME)/ -o $(DISTDIR)/$(DISTNAME).tar.gz HEAD
	$(MAKE) -f vaxGNUmakefile kit KIT=$(DISTDIR)/$(DISTKIT)
	cd $(DISTDIR) && for f in $(DISTNAME).tar.gz $(DISTKIT); do \
	  sha256sum $$f > $$f.sha256 || exit 1; done
	@echo "dist: $(DISTDIR)/$(DISTNAME).tar.gz and $(DISTDIR)/$(DISTKIT)"

# make distcheck makes them, then unpacks the tarball in a new temporary
# directory and builds and tests it there with voc and with poc, so that a
# file git does not track, or a test that needs this tree, fails it. make
# corpus is not run there: it needs the other repositories. LDFLAGS, which
# this make exports with its own path to the spill object, is unset for
# the make in the tarball, which adds its own.
distcheck: dist
	@d=$$(mktemp -d) && trap 'rm -rf "$$d"' EXIT && \
	  tar -xzf $(DISTDIR)/$(DISTNAME).tar.gz -C "$$d" && \
	  env -u LDFLAGS $(MAKE) -C "$$d/$(DISTNAME)" test && \
	  env -u LDFLAGS $(MAKE) -C "$$d/$(DISTNAME)" -f pocGNUmakefile test-poc && \
	  echo "distcheck: $(DISTNAME).tar.gz builds and passes its tests"

# make dist-sign writes the detached signatures, .asc, of the tarball and
# the kit, with gpg's default key, or GPG_KEY's.
dist-sign:
	for f in $(DISTNAME).tar.gz $(DISTKIT); do \
	  gpg --armor --detach-sign $(if $(GPG_KEY),--local-user $(GPG_KEY)) \
	    $(DISTDIR)/$$f || exit 1; done

install: $(BUILDDIR)/Opp
	install -d $(BINDIR)
	install -m 755 $(BUILDDIR)/Opp $(BINDIR)/vopp
	install -d $(MANDIR)
	echo '.so man1/opp.1' > $(MANDIR)/vopp.1
	chmod 644 $(MANDIR)/vopp.1

uninstall:
	rm -f $(BINDIR)/vopp $(MANDIR)/vopp.1

clean:
	-rm -rfv $(BUILDDIR) $(DISTDIR)
