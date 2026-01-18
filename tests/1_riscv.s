# Some settings
    .option pic
    .attribute unaligned_access, 1
    .attribute stack_align, 16

# Beginning of things

# Global variables
.data

    .align 3
    print_a:
        .asciz "Hello World !\n"
        .align 3

# Entry point
.text
    .global _start

# Main
_start:

    # Print "Hello World !\n"
    la a1, print_a  # load adress of string
    li a2, 15       # length of the string
    li a7, 64       # syscall number for write
    li a0, 1        # file descriptor 1 (stdout)
    ecall           # make the system call

    # Exit system call
    li a7, 93   # syscall number for exit
    li a0, 0    # exit code 0
    ecall       # make the system call

