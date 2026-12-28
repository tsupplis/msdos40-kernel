# Translate host paths beneath the project drive for DOS tools.
dospath = C:\$(subst /,\,$(patsubst $(abspath $(EMU2_DRIVE_C))/%,%,$(abspath $(1))))

# NOSRVBLD writes beside its input. Stage the skeleton locally so concurrent
# command builds generate independent message includes.
COUNTRY ?= usa-ms
NOSRVBLD ?= $(EMU2) $(SDKBIN)/nosrvbld.exe
showhelp.cl1: $(ROOT)/common/showhelp.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
              $(SDKBIN)/nosrvbld.exe $(ROOT)/common/showhelp.mk
	cp $< showhelp.skl
	$(NOSRVBLD) showhelp.skl '$(call dospath,$(MSGDIR))\$(COUNTRY).msg' > /dev/null
	rm -f showhelp.skl
