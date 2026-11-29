V ?= v
VFLAGS ?= -cc clang
export VFLAGS

.PHONY: install check
install:
	"$(V)" -path "$(CURDIR)|@vlib|@vmodules" run tools/build install

check:
	bash .github/scripts/install-ui2.sh
	"$(V)" -path "$(CURDIR)|$(CURDIR)/.witty-build/ui2-modules|@vlib|@vmodules" -d managed_native -d app_runtime_ui2 -d ui2_custom_rendering -check .
