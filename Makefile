.SUFFIXES:

ifeq ($(strip $(PSL1GHT)),)
$(error Set PSL1GHT to the path of the PSL1GHT SDK)
endif

TITLE      := Brotato PS3 - Prototipo
APPID      := BRTATO001
CONTENTID  := UP0001-$(APPID)_00-0000000000000000
ICON0      := content/ICON0.PNG
PKGFILES   := content

include $(PSL1GHT)/ppu_rules

TARGET     := brotato_ps3
BUILD      := build
SOURCES    := src
DATA       := data
INCLUDES   := include

CFLAGS     = -O2 -Wall -mcpu=cell $(MACHDEP) $(INCLUDE)
CXXFLAGS   = $(CFLAGS) -std=gnu++98
LDFLAGS    = $(MACHDEP) -Wl,-Map,$(notdir $@).map
LIBS       := -lrsx -lgcm_sys -lio -lsysutil -lpngdec -lsysmodule -lrt -llv2 -lm
LIBDIRS    :=

ifneq ($(BUILD),$(notdir $(CURDIR)))

export OUTPUT  := $(CURDIR)/$(TARGET)
export VPATH   := $(foreach dir,$(SOURCES),$(CURDIR)/$(dir)) \
                  $(foreach dir,$(DATA),$(CURDIR)/$(dir))
export DEPSDIR := $(CURDIR)/$(BUILD)
export BUILDDIR:= $(CURDIR)/$(BUILD)

CFILES   := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.c)))
CPPFILES := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.cpp)))
sFILES   := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.s)))
SFILES   := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.S)))
BINFILES := $(foreach dir,$(DATA),$(notdir $(wildcard $(dir)/*.*)))

ifeq ($(strip $(CPPFILES)),)
export LD := $(CC)
else
export LD := $(CXX)
endif

export OFILES := $(addsuffix .o,$(BINFILES)) $(CPPFILES:.cpp=.o) \
                 $(CFILES:.c=.o) $(sFILES:.s=.o) $(SFILES:.S=.o)
export INCLUDE := $(foreach dir,$(INCLUDES),-I$(CURDIR)/$(dir)) \
                  $(foreach dir,$(LIBDIRS),-I$(dir)/include) \
                  $(LIBPSL1GHT_INC) -I$(CURDIR)/$(BUILD)
export LIBPATHS := $(foreach dir,$(LIBDIRS),-L$(dir)/lib) $(LIBPSL1GHT_LIB)
export OUTPUT  := $(CURDIR)/$(TARGET)

.PHONY: all clean pkg $(BUILD)
all: pkg

pkg: $(BUILD) $(OUTPUT).pkg

$(OUTPUT).pkg: $(OUTPUT).self
	@echo building pkg ... $(notdir $@)
	@mkdir -p $(BUILD)/pkg/USRDIR
	@cp $(ICON0) $(BUILD)/pkg/ICON0.PNG
	@$(SELF_NPDRM) $(SCETOOL_FLAGS) --np-content-id=$(CONTENTID) --encrypt $(BUILDDIR)/$(TARGET).elf $(BUILDDIR)/pkg/USRDIR/EBOOT.BIN
	@test -s $(BUILDDIR)/pkg/USRDIR/EBOOT.BIN
	@$(SFO) --title "$(TITLE)" --appid "$(APPID)" -f $(SFOXML) $(BUILDDIR)/pkg/PARAM.SFO
	@if [ -n "$(PKGFILES)" -a -d "$(PKGFILES)" ]; then cp -rf $(PKGFILES)/* $(BUILD)/pkg/; fi
	@$(PKG) --contentid $(CONTENTID) $(BUILDDIR)/pkg/ $@ > /dev/null

$(BUILD):
	@[ -d $@ ] || mkdir -p $@
	@$(MAKE) --no-print-directory -C $(BUILD) -f $(CURDIR)/Makefile

clean:
	@echo clean ...
	@rm -rf $(BUILD) $(OUTPUT).elf $(OUTPUT).self $(OUTPUT).pkg

else

DEPENDS := $(OFILES:.o=.d)

$(OUTPUT).self: $(OUTPUT).elf
$(OUTPUT).elf: $(OFILES)

%.bin.o: %.bin
	@echo $(notdir $<)
	@$(bin2o)

-include $(DEPENDS)

endif
