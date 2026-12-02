V ?= v
VFLAGS ?= -cc clang
export VFLAGS

.PHONY: install check patch-v
install:
	"$(V)" -path "$(CURDIR)|@vlib|@vmodules" run tools/build install

check:
	bash .github/scripts/install-ui2.sh
	"$(V)" -path "$(CURDIR)|$(CURDIR)/.witty-build/ui2-modules|@vlib|@vmodules" -d managed_native -d app_runtime_ui2 -d ui2_custom_rendering -check .

# Apply Witty's V patches to the checkout of the V in use, then rebuild it.
patch-v:
	bash .github/scripts/patch-v.sh "$$(dirname "$$(readlink -f "$$(command -v "$(V)")")")"
	cd "$$(dirname "$$(readlink -f "$$(command -v "$(V)")")")" && env -u VEXE $(MAKE)
