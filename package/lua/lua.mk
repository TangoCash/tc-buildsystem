################################################################################
#
# lua
#
################################################################################

# LUA_ABIVERSION is in package/luainterpreter/luainterpreter.mk
LUA_VERSION = 5.5.1
LUA_DIR = lua-$(LUA_VERSION)
LUA_SOURCE = lua-$(LUA_VERSION).tar.gz
LUA_SITE = https://www.lua.org/ftp

LUA_MAKE_ARGS = \
	linux

# Since Lua 5.3 a float with a fraction is an error where an integer is asked
# for. F2Ifloor rounds it down instead, so that a script may still hand on
# (width - dx) / 2 as a position.
LUA_MYCFLAGS = \
	-std=gnu99 \
	-DLUA_COMPAT_MATHLIB \
	-DLUA_FLOORN2I=F2Ifloor

LUA_MAKE_OPTS = \
	PKG_VERSION=$(LUA_VERSION) \
	MYCFLAGS="$(LUA_MYCFLAGS)" \
	$(TARGET_CONFIGURE_ENVIRONMENT) \
	AR="$(TARGET_AR) rcu" \
	LDFLAGS="$(TARGET_LDFLAGS)"

LUA_MAKE_INSTALL_OPTS = \
	INSTALL_TOP=$(TARGET_prefix) \
	INSTALL_MAN=$(TARGET_DIR)$(REMOVE_man1dir)

define LUA_MAKE_PC
	$(CD) $(PKG_BUILD_DIR); \
		$($(PKG)_MAKE) pc INSTALL_TOP=$(TARGET_prefix) > $(TARGET_libdir)/pkgconfig/lua.pc
endef
LUA_POST_BUILD_HOOKS += LUA_MAKE_PC

define LUA_TARGET_CLEANUP
	$(TARGET_RM) $(TARGET_bindir)/luac
endef
LUA_TARGET_FINALIZE_HOOKS += LUA_TARGET_CLEANUP

lua: | $(TARGET_DIR)
	$(call generic-package)

# -----------------------------------------------------------------------------

HOST_LUA_PATCH = 0001-fix-LUA_ROOT.patch

HOST_LUA_MAKE_ARGS = \
	linux

HOST_LUA_MAKE_INSTALL_OPTS = \
	INSTALL_TOP=$(HOST_DIR) \
	INSTALL_MAN=$(HOST_DIR)/share/man/man1

HOST_LUA_BINARY = $(HOST_DIR)/bin/lua

host-lua: | $(HOST_DIR)
	$(call host-generic-package)
