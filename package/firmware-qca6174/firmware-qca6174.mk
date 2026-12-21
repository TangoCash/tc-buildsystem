################################################################################
#
# firmware-qca6174
#
################################################################################

# the firmware of the internal QCA6174 Wi-Fi/Bluetooth of the osmio4k and
# osmio4kplus; as oe-alliance
# (meta-oe/recipes-kernel/linux-firmwares/firmware-qca6174.bb)
FIRMWARE_QCA6174_VERSION = 2
FIRMWARE_QCA6174_DIR = firmware-qca6174_v$(FIRMWARE_QCA6174_VERSION)
FIRMWARE_QCA6174_SOURCE = firmware-qca6174_v$(FIRMWARE_QCA6174_VERSION).zip
FIRMWARE_QCA6174_SITE = https://source.mynonpublic.com/edision

FIRMWARE_QCA6174_EXTRACT_DIR = $($(PKG)_DIR)

# <file in the archive>:<path below /lib/firmware>
FIRMWARE_QCA6174_FILES = \
	btfw32.tlv:btfw32.tlv \
	board.bin:ath10k/QCA6174/hw3.0/board.bin \
	firmware-4.bin:ath10k/QCA6174/hw3.0/firmware-4.bin \
	bdwlan30.bin:bdwlan30.bin \
	otp30.bin:otp30.bin \
	qwlan30.bin:qwlan30.bin \
	utf30.bin:utf30.bin \
	wlan/cfg.dat:wlan/cfg.dat \
	wlan/qcom_cfg.ini:wlan/qcom_cfg.ini \
	nvm_00440302.bin:qca/nvm_00440302.bin \
	rampatch_00440302.bin:qca/rampatch_00440302.bin

define FIRMWARE_QCA6174_INSTALL_FILES
	$(foreach f,$(FIRMWARE_QCA6174_FILES),\
		$(INSTALL_DATA) -D $(PKG_BUILD_DIR)/$(firstword $(subst :, ,$(f))) \
			$(TARGET_base_libdir)/firmware/$(lastword $(subst :, ,$(f)))$(sep))
endef
FIRMWARE_QCA6174_INDIVIDUAL_HOOKS += FIRMWARE_QCA6174_INSTALL_FILES

firmware-qca6174: | $(TARGET_DIR)
	$(call individual-package)
