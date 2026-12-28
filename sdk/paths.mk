# Host paths. Each component sets ROOT before including this file.
SDK    ?= $(ROOT)/sdk
SDKBIN ?= $(SDK)/bin
SDKINC ?= $(SDK)/include
SDKLIB ?= $(SDK)/lib

# Project files are visible to DOS under the emu2 C: mount.
dospath = C:\$(subst /,\,$(patsubst $(abspath $(EMU2_DRIVE_C))/%,%,$(abspath $(1))))

# CL starts compiler passes and LIB and DBOF inspect their executable paths.
# Use the project mount if possible. An external SDK needs its own DOS drives.
ifeq ($(filter-out $(abspath $(ROOT))/%,$(abspath $(SDKBIN) $(SDKINC))),)
SDK_C_ENV = INCLUDE='$(call dospath,$(SDKINC))' PATH='$(call dospath,$(SDKBIN))'
else
export EMU2_DRIVE_G = $(abspath $(SDKBIN))
export EMU2_DRIVE_H = $(abspath $(SDKINC))
SDK_C_ENV = INCLUDE='H:\' PATH='G:\'
endif
