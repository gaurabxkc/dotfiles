# Build the brightness slider cffi module.
#   make          -- build brightness_slider.so
#   make clean
#
# waybar_cffi_module.h is vendored from the Waybar source (0.15.0); the package
# does not ship it. If waybar's ABI version ever moves past 2, re-fetch it and
# update wbcffi_version in the .c file to match.
CFLAGS  += -O2 -Wall -Wextra -fPIC $(shell pkg-config --cflags gtk+-3.0)
LDFLAGS += -shared
LDLIBS  += $(shell pkg-config --libs gtk+-3.0) -lm

brightness_slider.so: brightness_slider.c waybar_cffi_module.h
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $< $(LDLIBS)

clean:
	rm -f brightness_slider.so

.PHONY: clean
