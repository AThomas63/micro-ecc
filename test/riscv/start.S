.section .text.init
.globl _start
_start:
    la sp, __stack_top
    la gp, __global_pointer$
    la t0, _start_crt0
    jr t0
