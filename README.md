# syscall-tracer

An eBPF program that traces every `execve` syscall system-wide and prints the PID, parent process name, and full executable path in real time.

## What it demonstrates

- Attaching to a kernel **tracepoint** (`syscalls/sys_enter_execve`)
- Using a **ring buffer** map for high-throughput, low-overhead event delivery
- **CO-RE** (Compile Once, Run Everywhere) via `vmlinux.h` + BTF
- Generating a **BPF skeleton** with `bpftool gen skeleton` for clean user-space loading

## VM setup (OrbStack)

The VM (`ebpflab2`) runs Ubuntu 22.04 on OrbStack with the OrbStack kernel (7.x).
It must be created **without** isolated mode — isolated mode applies a seccomp filter that blocks the BPF syscall.

Dependencies installed inside the VM:
- `clang`, `llvm`, `libelf-dev` — BPF compilation
- `libbpf` v1.8 (built from source) — system package (v0.5) is too old for this kernel's BTF
- `bpftool` v7.8 (built from source at `/tmp/bpftool`)

## Building

```bash
make
```

This will:
1. Dump `vmlinux.h` from the running kernel's BTF via `bpftool`
2. Compile `tracer.bpf.c` to BPF bytecode with `clang -target bpf`
3. Generate `tracer.skel.h` with `bpftool gen skeleton`
4. Compile the user-space loader `tracer.c` against libbpf 1.8

Output binary: `.output/tracer`

## Running

```bash
sudo .output/tracer
```

Example output:
```
Tracing execve syscalls... Press Ctrl-C to stop.
PID      COMM             EXEC
---      ----             ----
PID 1234   COMM bash              EXEC /usr/bin/ls
PID 1235   COMM bash              EXEC /usr/bin/whoami
PID 1236   COMM sshd              EXEC /bin/bash
```

Press `Ctrl-C` to stop.

## Project layout

```
syscall-tracer/
├── tracer.bpf.c      # kernel-side BPF program (tracepoint hook)
├── tracer.c          # user-space loader (ring buffer consumer)
├── Makefile          # build: vmlinux.h → .bpf.o → .skel.h → binary
└── .output/          # build artifacts (gitignored)
```
