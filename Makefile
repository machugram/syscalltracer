OUTPUT  := .output
CLANG   := clang
CC      := gcc
ARCH    := $(shell uname -m | sed 's/x86_64/x86/' | sed 's/aarch64/arm64/')

# Use locally-built libbpf if present (newer than system package), else fall back to pkg-config
LIBBPF_LOCAL  := /tmp/libbpf-install/usr/lib64
LIBBPF_BUILD  := /tmp/libbpf-build

ifneq ($(wildcard $(LIBBPF_BUILD)/libbpf.a),)
LIBBPF_CFLAGS := -I$(LIBBPF_LOCAL)/../include
LIBBPF_LIBS   := $(LIBBPF_BUILD)/libbpf.a -lelf -lz
else
LIBBPF_CFLAGS := $(shell pkg-config --cflags libbpf)
LIBBPF_LIBS   := $(shell pkg-config --libs libbpf)
endif

.PHONY: all clean

all: $(OUTPUT)/tracer

$(OUTPUT):
	mkdir -p $@

# Generate vmlinux.h from BTF
$(OUTPUT)/vmlinux.h: | $(OUTPUT)
	bpftool btf dump file /sys/kernel/btf/vmlinux format c > $@

# Symlink vmlinux.h where the BPF source can find it
vmlinux.h: $(OUTPUT)/vmlinux.h
	ln -sf $(OUTPUT)/vmlinux.h vmlinux.h

# Compile BPF kernel-side program to object
$(OUTPUT)/tracer.bpf.o: tracer.bpf.c vmlinux.h | $(OUTPUT)
	$(CLANG) -g -O2 -target bpf -D__TARGET_ARCH_$(ARCH) \
		$(LIBBPF_CFLAGS) -c $< -o $@

# Generate BPF skeleton header
$(OUTPUT)/tracer.skel.h: $(OUTPUT)/tracer.bpf.o | $(OUTPUT)
	bpftool gen skeleton $< > $@

# Symlink skeleton where the user-space source can find it
tracer.skel.h: $(OUTPUT)/tracer.skel.h
	ln -sf $(OUTPUT)/tracer.skel.h tracer.skel.h

# Compile user-space loader
$(OUTPUT)/tracer: tracer.c tracer.skel.h | $(OUTPUT)
	$(CC) -g -Wall -o $@ $< $(LIBBPF_CFLAGS) $(LIBBPF_LIBS)

clean:
	rm -rf $(OUTPUT) vmlinux.h tracer.skel.h
