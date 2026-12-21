################################################################################
#
# lua-cjson
#
################################################################################

LUA_CJSON_VERSION = 2.1.0.20
LUA_CJSON_DIR = lua-cjson-$(LUA_CJSON_VERSION)
LUA_CJSON_SOURCE = lua-cjson-$(LUA_CJSON_VERSION).tar.gz
LUA_CJSON_SITE = $(call github,openresty,lua-cjson,$(LUA_CJSON_VERSION))

# the newest rockspec the sources bring along
LUA_CJSON_ROCKSPEC = lua-cjson-2.1.0.17-1.rockspec
LUA_CJSON_SUBDIR = .

define LUA_CJSON_TARGET_CLEANUP
	$(TARGET_RM) $(TARGET_libdir)/luarocks
endef
LUA_CJSON_TARGET_FINALIZE_HOOKS += LUA_CJSON_TARGET_CLEANUP

lua-cjson: | $(TARGET_DIR)
	$(call luarocks-package)
