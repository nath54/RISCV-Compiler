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
    la a1, tmp_buffer         # Address of input buffer
    li a2, 64                 # Length of buffer
    li a7, 63                 # Syscall for read
    li a0, 0                  # File descriptor: stdin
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


