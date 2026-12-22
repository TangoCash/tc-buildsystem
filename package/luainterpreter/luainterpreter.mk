################################################################################
#
# luainterpreter
#
################################################################################

# The lua or luajit of BS_PACKAGE_LUAINTERPRETER (as Buildroot's virtual
# luainterpreter). Only one of them can be in the target, as both install lua.h
# to the same place, and the modules built for the one do not load in the
# other. luarocks and luke build the modules for the version of the interpreter
# that runs them, so the host has the same one.
LUAINTERPRETER_DEPENDENCIES = $(BS_PACKAGE_LUAINTERPRETER)

ifeq ($(BS_PACKAGE_LUAINTERPRETER),luajit)
  LUA_ABIVERSION = 5.1
  LUA_LDLIB = -lluajit-5.1
else
  LUA_ABIVERSION = 5.5
  LUA_LDLIB = -llua
endif

# what the other interpreter has left behind in host or target
ifeq ($(MAKELEVEL),0)
  LUAINTERPRETER_OTHER = $(filter-out $(BS_PACKAGE_LUAINTERPRETER),lua luajit)
  ifneq ($(wildcard $(HOST_DEPS_DIR)/host-$(LUAINTERPRETER_OTHER) $(DEPS_DIR)/$(LUAINTERPRETER_OTHER)),)
    $(warning BS_PACKAGE_LUAINTERPRETER is $(BS_PACKAGE_LUAINTERPRETER), but $(LUAINTERPRETER_OTHER) is still built in host or target)
    $(warning host-tools and target must be built anew)
  endif
endif

luainterpreter: | $(TARGET_DIR)
	$(call virtual-package)

# -----------------------------------------------------------------------------

HOST_LUAINTERPRETER_DEPENDENCIES = host-$(BS_PACKAGE_LUAINTERPRETER)

host-luainterpreter: | $(HOST_DIR)
	$(call host-virtual-package)
