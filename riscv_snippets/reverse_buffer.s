# Function reverse_buffer
# Input:
#   - a0 : address of buffer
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
