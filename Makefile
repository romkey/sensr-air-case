# Build the printable files and README images for the Sensr Air case.
#
#   make          STLs, 3MFs and images for every case
#   make check    compile every part with warnings as errors, look for collisions
#   make lint     lint the OpenSCAD and Python sources
#   make clean

MAC_OPENSCAD := /Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD
OPENSCAD ?= $(if $(wildcard $(MAC_OPENSCAD)),$(MAC_OPENSCAD),openscad)
# Newer OpenSCAD builds have the much faster Manifold backend
OPENSCAD_FLAGS ?= $(shell $(OPENSCAD) --help 2>&1 | grep -q -- --backend && echo --backend=manifold)
PYTHON ?= python3

SRC := sensr-air-case.scad
# <variant> is the desk case, <variant>-<mount> the wall-mounted ones
VARIANTS := base light \
  base-wall-portrait light-wall-portrait base-wall-landscape light-wall-landscape
PARTS := shell_main shell_accent panel_main panel_accent
VIEWS := face front back exploded

STLS := $(foreach v,$(VARIANTS),$(foreach p,$(PARTS),stl/sensr-air-case-$(v)-$(p).stl))
MODELS := $(foreach v,$(VARIANTS),3mf/sensr-air-case-$(v).3mf)
IMAGES := $(foreach v,$(VARIANTS),$(foreach i,$(VIEWS),images/$(v)-$(i).png))

, := ,
empty :=
space := $(empty) $(empty)
# $(1) = case name; gives the -D flags that select it
words_of = $(subst -, ,$(1))
mount_of = $(or $(subst $(space),_,$(strip $(wordlist 2,9,$(call words_of,$(1))))),desk)
case_flags = -D 'variant="$(firstword $(call words_of,$(1)))"' -D 'mount="$(call mount_of,$(1))"'
IMG_FLAGS := --render --imgsize=1200,1200 --colorscheme=Tomorrow --viewall --autocenter

.PHONY: all stl 3mf images check lint clean
.SECONDARY:

all: stl 3mf images
stl: $(STLS)
3mf: $(MODELS)
images: $(IMAGES)

# $(1) = case name, $(2) = part
define STL_RULE
stl/sensr-air-case-$(1)-$(2).stl: $(SRC)
	@mkdir -p stl
	$(OPENSCAD) $(OPENSCAD_FLAGS) --hardwarnings --export-format=binstl -o $$@ \
	  $(call case_flags,$(1)) -D 'part="$(2)"' $$<
endef
$(foreach v,$(VARIANTS),$(foreach p,$(PARTS),$(eval $(call STL_RULE,$(v),$(p)))))

3mf/sensr-air-case-%.3mf: $(foreach p,$(PARTS),stl/sensr-air-case-%-$(p).stl) scripts/make_3mf.py
	$(PYTHON) scripts/make_3mf.py $@ \
	  --object shell main=stl/sensr-air-case-$*-shell_main.stl accent=stl/sensr-air-case-$*-shell_accent.stl \
	  --object panel main=stl/sensr-air-case-$*-panel_main.stl accent=stl/sensr-air-case-$*-panel_accent.stl

# $(1) = case name, $(2) = view, $(3) = part, $(4) = camera rotation, $(5) = extra defines
define IMAGE_RULE
images/$(1)-$(2).png: $(SRC)
	@mkdir -p images
	$(OPENSCAD) $(OPENSCAD_FLAGS) $(IMG_FLAGS) --camera=0,0,0,$(4),400 -o $$@ \
	  $(call case_flags,$(1)) -D 'part="$(3)"' $(5) $$<
endef
$(foreach v,$(VARIANTS),\
  $(eval $(call IMAGE_RULE,$(v),face,assembly,90$(,)0$(,)0,-D show_boards=false --projection=o))\
  $(eval $(call IMAGE_RULE,$(v),front,assembly,78$(,)0$(,)28,-D show_boards=false))\
  $(eval $(call IMAGE_RULE,$(v),back,assembly,72$(,)0$(,)205,-D show_boards=false))\
  $(eval $(call IMAGE_RULE,$(v),exploded,exploded,72$(,)0$(,)58,)))

# The interference part is the overlap between the case and the boards, and
# between the shell and the panel. OpenSCAD refuses to export an empty object,
# so a successful export here means something collides.
check: $(addprefix check-,$(VARIANTS))
	@echo "check passed"

check-%:
	@set -e; for p in $(PARTS); do \
	  echo "compile $* $$p"; \
	  $(OPENSCAD) $(OPENSCAD_FLAGS) --hardwarnings -o /dev/null --export-format=echo \
	    $(call case_flags,$*) -D "part=\"$$p\"" $(SRC); \
	done; \
	echo "collisions $*"; \
	rm -f .interference-$*.stl; \
	$(OPENSCAD) $(OPENSCAD_FLAGS) -o .interference-$*.stl \
	  $(call case_flags,$*) -D 'part="interference"' $(SRC) 2>/dev/null || true; \
	if [ -s .interference-$*.stl ]; then \
	  echo "error: parts collide in $* (see .interference-$*.stl)"; exit 1; \
	fi; rm -f .interference-$*.stl

lint:
	sca2d $(SRC)
	ruff check scripts
	ruff format --check scripts

clean:
	rm -rf stl 3mf images .interference*.stl
