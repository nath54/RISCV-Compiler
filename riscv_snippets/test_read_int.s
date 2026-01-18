# Some settings
    .option pic
    .attribute unaligned_access, 1
    .attribute stack_align, 16

# Beginning of things

# Global variables
.data

    .align 3
    tmp_buffer:
        .space 64

    .align 3
    print_a:
        .asciz "\nEntrez un premier nombre : "


    .align 3
    print_b:
        .asciz "\nEntrez un deuxième nombre : "


    .align 3
    print_c:
        .asciz "\nLa somme de ces deux nombre est : "


    .align 3
    print_d:
        .asciz "\nLa soustraction de ces deux nombre est : "


    .align 3
    print_e:
        .asciz "\nLa multiplication de ces deux nombre est : "


    .align 3
    print_f:
        .asciz "\nLa division de ces deux nombre est : "


    .align 3
    print_g:
        .asciz "\n\n"

    .align 3


# Entry point
.text
    .global _start

# Main
_start:

    addi sp, sp, -32                # Create space on the stack

    # Print "Entrez un premier nombre : "
    la a1, print_a                  # load adress of string
    li a2, 27                       # length of the string
    li a7, 64                       # syscall number for write
    li a0, 1                        # file descriptor 1 (stdout)
    ecall                           # make the system call

    # Read int
    li a2, 10
    call read_int
    sd a3, 0(sp)


    # Print "\nEntrez un deuxième nombre : "
    la a1, print_b                  # load adress of string
    li a2, 29                       # length of the string
    li a7, 64                       # syscall number for write
    li a0, 1                        # file descriptor 1 (stdout)
    ecall                           # make the system call

    # Read int
    li a2, 10
    call read_int
    sd a3, 8(sp)

    #
    ld a4, 0(sp)                    #
    ld a5, 8(sp)                    #

    #
    add a3, a4, a5

    # Print "\nLa somme de ces deux nombre est : "
    la a1, print_c                  # load adress of string
    li a2, 35                       # length of the string
    li a7, 64                       # syscall number for write
    li a0, 1                        # file descriptor 1 (stdout)
    ecall                           # make the system call

    #
    li a2, 10
    call print_int

    #
    sub a3, a4, a5

    # Print "\nLa soustraction de ces deux nombre est : "
    la a1, print_d                  # load adress of string
    li a2, 42                       # length of the string
    li a7, 64                       # syscall number for write
    li a0, 1                        # file descriptor 1 (stdout)
    ecall                           # make the system call

    #
    li a2, 10
    call print_int

    #
    mul a3, a4, a5

    # Print "\nLa multiplication de ces deux nombre est : "
    la a1, print_e                  # load adress of string
    li a2, 44                       # length of the string
    li a7, 64                       # syscall number for write
    li a0, 1                        # file descriptor 1 (stdout)
    ecall                           # make the system call

    #
    li a2, 10
    call print_int

    #
    divu a3, a4, a5

    # Print "\nLa division de ces deux nombre est : "
    la a1, print_f                  # load adress of string
    li a2, 38                       # length of the string
    li a7, 64                       # syscall number for write
    li a0, 1                        # file descriptor 1 (stdout)
    ecall                           # make the system call

    #
    li a2, 10
    call print_int

    # Print "\n\n"
    la a1, print_g                  # load adress of string
    li a2, 2                       # length of the string
    li a7, 64                       # syscall number for write
    li a0, 1                        # file descriptor 1 (stdout)
    ecall                           # make the system call

    # Exit system call
    li a7, 93                       # syscall number for exit
    li a0, 0                        # exit code 0
    ecall                           # make the system call



# Function read_int
# Input:
#   - a2 : digit base (ex: binary = 2, decimal = 10, hexadecimal = 16)
# Output:
#   the number read from the console will be stored in a3

read_int:

    addi sp, sp, -32                # Create space on the stack
    sd ra, 24(sp)                   # Save return address
    sd a2, 16(sp)                   # Save a2

    # Read user input
    la a1, tmp_buffer               # Address of input buffer
    li a2, 64                       # Length of buffer
    li a7, 63                       # Syscall for read
    li a0, 0                        # File descriptor: stdin
    ecall

    # Convert user input into number
    la a0, tmp_buffer               # Buffer address
    li a1, 64                       # Length of buffer
    ld a2, 16(sp)                   # Load a2 from stack, Decimal base
    call str_to_int                 # Call the function to convert the str to int
    # The result is now in a3

    ld ra, 24(sp)                   # Restore return address
    addi sp, sp, 32                 # Deallocate stack space

    ret                             # End of the function, returning to ra


# Function str_to_int
# Input:
#   - a0 : adress of buffer
#   - a1 : length of buffer
#   - a2 : digit base (ex: binary = 2, decimal = 10, hexadecimal = 16)
# Output:
#   - a3 : number from buffer

# Registers that will be overwritten:
#  a3, t0, t1, t2, t3, t4, t5
#


str_to_int:

    addi sp, sp, -32                # Create space on the stack
    sd ra, 24(sp)                   # Save return address

    li t0, 0                        # buffer cursor
    li t1, 0                        # current value
    li t2, 48                       # '0' in ASCII
    add t3, a2, t2                  # '0' + base in ASCII

loop_str_to_int:

    add t4, a0, t0                  # Getting the adress of the current buffer's character
    lb t5, 0(t4)                    # Getting the value of the current buffer's character

    blt t5, t2, fin_str_to_int      # Stop at the first character that doesn't work
    bgt t5, t3, fin_str_to_int      # Stop at the first character that doesn't work

    sub t5, t5, t2                  # Converting ASCII to digit
    mul t1, t1, a2                  # Multiplying the current decrypted value by the base
    add t1, t1, t5                  # Adding the new digit found

    addi t0, t0, 1                  # Incrementing the cursor
    bge t0, a1, fin_str_to_int      # If it reach the end of the buffer, stop

    j loop_str_to_int


fin_str_to_int:

    mv a3, t1                       # Result in a3

    ld ra, 24(sp)                   # Restore return address
    addi sp, sp, 32                 # Deallocate stack space

    ret                             # End of the function, returning to ra



# Function print_int
# Input:
#   - a3 : number to print

# Output :
#   Nothing, the int will be printed

# Registers that will be overwritten:
#  t0, t1, t2, t3, t4, t5, t6
#

print_int:

    addi sp, sp, -64                # Create space on the stack
    sd ra, 32(sp)                   # Save return address
    sd a0, 24(sp)                   # Save a0 register
    sd a1, 16(sp)                    # Save a1 register
    sd a2, 8(sp)                    # Save a2 register
    sd a7, 0(sp)                    # Save a7 register

    la a0, tmp_buffer               # Tmp Buffer's address (it is meant for that)
    li a1, 64                       # Length of Tmp Buffer
    li a2, 10                       # Decimal base

    call int_to_str                 # Converting the int into str, the tmp buffer is now filled with the number

    # Print the buffer
    la a1, tmp_buffer               # load address of string
    li a2, 64                       # length of the string
    li a7, 64                       # syscall number for write
    li a0, 1                        # file descriptor 1 (stdout)
    ecall                           # make the system call

    ld a7, 0(sp)                    # Restore a7 register
    ld a2, 8(sp)                    # Restore a2 register
    ld a1, 16(sp)                   # Restore a1 register
    ld a0, 24(sp)                   # Restore a0 register
    ld ra, 32(sp)                   # Restore return address
    addi sp, sp, 64                 # Deallocate stack space

    ret                             # End of the function, returns to ra



# Function int_to_str
# Input:
#   - a0 : adress of buffer
#   - a1 : length of buffer
#   - a2 : digit base (ex: binary = 2, decimal = 10, hexadecimal = 16)
#   - a3 : number from buffer

# Output :
#   Nothing, the string will be in the buffer a0

int_to_str:

    addi sp, sp, -32                # Create space on the stack
    sd ra, 24(sp)                   # Save return address

    li t0, 0                        # buffer cursor
    mv t1, a3                       # current reminder
    li t2, 48                       # '0' in ASCII
    add t3, a2, t2                  # '0' + base in ASCII

loop_int_to_str:

    rem t4, t1, a2                  # reminder
    div t1, t1, a2                  # division by base

    add t4, t2, t4                  # convert to ASCII

    add t5, a0, t0                  # Getting the adress of the current buffer's character
    sb t4, 0(t5)                    # Storing the new value of the current buffer's character

    addi  t0, t0, 1                 # Increment the buffer's cursor
    bge t0, a1, fin_int_to_str      # If it reach the end of the buffer, it quits

    beq t1, zero, fin_int_to_str    # If the remainder is at 0, it quits

    j loop_int_to_str               # Else, everything is right, we redo the loop again

fin_int_to_str:

    add t5, a0, t0                  # Address of the next buffer position
    sb zero, 0(t5)                  # Null-terminate the string

    addi a1, t0, 0                  # t0 is the cursor's position at the end
    call reverse_buffer             # Reverse the buffer, because int to str write the number inversed in the buffer

    ld ra, 24(sp)                   # Restore return address
    addi sp, sp, 32                 # Deallocate stack space

    ret                             # End of the function, returns to ra




# Function reverse_buffer
# Input:
#   - a0 : adress of buffer
#   - a1 : length of buffer
# Output:
#   Nothing, just the buffer is reversed

reverse_buffer:

    addi sp, sp, -32                # Create space on the stack
    sd ra, 24(sp)                   # Save return address

    li t0, 0                        # buffer cursor
    mv t1, a1                       # Get the length of the buffer into t1
    li t2, 2
    divu t1, t1, t2                 # Get the middle length of buffer

loop_reverse_buffer:

    add t2, a0, a1                  # Get the adress of the end of the buffer
    addi t2, t2, -1                 #
    sub t2, t2, t0                  # Get the adress of the current buffer's character to inverse
    lb t3, 0(t2)                    # Get the value of the current buffer's character to inverse

    add t4, a0, t0                  # Get the adress of the current buffer's character
    lb t5, 0(t4)                    # Get the value of the current buffer's character

    sb t3, 0(t4)                    # Inverse the two values
    sb t5, 0(t2)                    # Inverse the two values

    addi t0, t0, 1                  # Next element
    bge t0, t1, fin_reverse_buffer  # Until reaching the end of the buffer

    j loop_reverse_buffer           # Everything is right, so we can loop

fin_reverse_buffer:

    ld ra, 24(sp)                   # Restore return address
    addi sp, sp, 32                 # Deallocate stack space

    ret                             # End of the function, returns to ra
