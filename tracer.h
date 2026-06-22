#ifndef TRACER_H
#define TRACER_H

#define TASK_COMM_LEN 16
#define FILENAME_LEN  64

struct event {
    unsigned int pid;
    char comm[TASK_COMM_LEN];
    char filename[FILENAME_LEN];
};

#endif /* TRACER_H */
