#include <stdio.h>
#include <signal.h>
#include <unistd.h>
#include <bpf/libbpf.h>
#include "tracer.skel.h"

#define TASK_COMM_LEN 16

struct event {
    unsigned int pid;
    char comm[TASK_COMM_LEN];
    char filename[64];
};

static volatile int running = 1;

static void handle_signal(int sig) { running = 0; }

static int handle_event(void *ctx, void *data, size_t sz)
{
    struct event *e = data;
    printf("PID %-6u  COMM %-16s  EXEC %s\n", e->pid, e->comm, e->filename);
    return 0;
}

int main(void)
{
    struct tracer_bpf *skel;
    struct ring_buffer *rb;
    int err;

    libbpf_set_strict_mode(LIBBPF_STRICT_ALL);
    signal(SIGINT, handle_signal);
    signal(SIGTERM, handle_signal);

    skel = tracer_bpf__open_and_load();
    if (!skel) {
        fprintf(stderr, "Failed to open/load BPF skeleton\n");
        return 1;
    }

    err = tracer_bpf__attach(skel);
    if (err) {
        fprintf(stderr, "Failed to attach BPF programs\n");
        goto cleanup;
    }

    rb = ring_buffer__new(bpf_map__fd(skel->maps.events), handle_event, NULL, NULL);
    if (!rb) {
        fprintf(stderr, "Failed to create ring buffer\n");
        err = 1;
        goto cleanup;
    }

    printf("Tracing execve syscalls... Press Ctrl-C to stop.\n");
    printf("%-8s %-16s %s\n", "PID", "COMM", "EXEC");
    printf("%-8s %-16s %s\n", "---", "----", "----");

    while (running) {
        err = ring_buffer__poll(rb, 100);
        if (err == -EINTR) {
            err = 0;
            break;
        }
        if (err < 0) {
            fprintf(stderr, "Ring buffer poll error: %d\n", err);
            break;
        }
    }

    ring_buffer__free(rb);
cleanup:
    tracer_bpf__destroy(skel);
    return err < 0 ? -err : 0;
}
