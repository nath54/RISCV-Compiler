# Some settings
    .option pic
    .attribute unaligned_access, 1
    .attribute stack_align, 16

# Beginning of things

# Global Variables
.data
    .align 3
    prompt:
        .asciz "Enter a number: "
        .align 3

    error_msg:
        .asciz "Error: Invalid input. Please enter a valid number.\n"
        .align 3

    result_msg:
        .asciz "\nResult: \n"
        .align 3

    newline:
        .asciz "\n"
        .align 3

    buffer:
        .space 16       # Buffer to store user input
        .align 3


# Entry point
.text
    .global _start

# Main
_start:

    # Print "Enter a number: "
    la a1, prompt             # Address of the prompt string
    li a2, 16                 # Length of the prompt string
    li a0, 1                  # File descriptor: stdout
    li a7, 64                 # Syscall for write
    ecall

    # Print "\n"
    la a1, newline            # Address of result message
    li a2, 1                  # Length of result message
    li a7, 64                 # Syscall for write
    li a0, 1                  # File descriptor: stdout
    ecall

    # Read user input
    la a1, buffer             # Address of input buffer
    li a2, 16                 # Length of buffer
    li a7, 63                 # Syscall for read
    li a0, 0                  # File descriptor: stdin
    ecall

    # Convert input string to integer
    la a0, buffer             # Address of input buffer
    call str_to_int           # Call string-to-int conversion function

    # # Check if the conversion was successful
    bnez a1, handle_error     # If result in a1 != 0, handle error

    li a0, 23

    # Increment the number
    addi a0, a0, 1            # Increment number in a0 by 1
    mv t0, a0

    # Print "\nResult: \n"
    la a1, result_msg         # Address of the prompt string
    li a2, 10                 # Length of the prompt string
    li a0, 1                  # File descriptor: stdout
    li a7, 64                 # Syscall for write
    ecall

    # Print Buffer
    la a1, buffer         # Address of the prompt string
    li a2, 16                 # Length of the prompt string
    li a0, 1                  # File descriptor: stdout
    li a7, 64                 # Syscall for write
    ecall

    # Print the result (integer)
    mv a1, t0                 # Move the result number to a1
    call print_int            # Print the integer

    # Print "\n"
    la a1, newline            # Address of result message
    li a2, 1                  # Length of result message
    li a7, 64                 # Syscall for write
    li a0, 1                  # File descriptor: stdout
    ecall

    # Exit the program
    li a7, 93                 # Syscall for exit
    li a0, 0                  # Exit code 0
    ecall

handle_error:
    # Print "Error: Invalid input. Please enter a valid number.\n"
    li a7, 64                 # Syscall for write
    li a0, 1                  # File descriptor: stdout
    la a1, error_msg          # Address of error message
    li a2, 52                 # Length of error message
    ecall

    # Exit the program
    li a7, 93                 # Syscall for exit
    li a0, 1                  # Exit code 1
    ecall

# Helper function: str_to_int
# Input: Address of input string in a0
# Output: Integer result in a0, error flag in a1 (0 if success, 1 if error)
str_to_int:
    addi t0, zero, 0          # Initialize result to 0
    addi t1, zero, 0          # Flag for error detection
loop:
    lbu t2, 0(a0)                   # Load a byte from input string
    beq t2, zero, end_str_to_int    # Exit loop if null terminator

    # Load ASCII bounds into temporary registers
    li t3, 48                 # ASCII '0'
    li t4, 57                 # ASCII '9'

    # Check if character is a digit
    blt t2, t3, error_flag    # If char < '0', set error flag
    bgt t2, t4, error_flag    # If char > '9', set error flag

    # Convert character to integer
    sub t2, t2, t3            # Subtract ASCII '0'

    # Multiply result by 10 and add current digit
    li t3, 10                 # Load multiplier (10)
    mul t0, t0, t3            # Multiply result by 10
    add t0, t0, t2            # Add the digit to result

    addi a0, a0, 1            # Move to the next character
    j loop                    # Repeat loop

error_flag:
    addi t1, zero, 1          # Set error flag to 1

end_str_to_int:
    mv a0, t0                 # Move result to a0
    mv a1, t1                 # Move error flag to a1
    ret                       # Return from function

# Helper function: print_int
# Input: Integer to print in a1
print_int:
    addi sp, sp, -16          # Allocate stack space
    sw a1, 0(sp)              # Save the integer to stack

    li t0, 10                 # Divider for extracting digits
    addi t1, zero, 0          # Initialize digit count

digit_extract:
    rem t2, a1, t0            # Extract last digit
    addi t2, t2, '0'          # Convert digit to ASCII
    sb t2, -1(sp)             # Store ASCII digit on stack
    addi t1, t1, 1            # Increment digit count
    div a1, a1, t0            # Remove last digit
    bnez a1, digit_extract    # Repeat if there are more digits

# Print digits in reverse order
print_digits:
    lb t2, -1(sp)             # Load ASCII digit from stack
    li a7, 64                 # Syscall for write
    li a0, 1                  # File descriptor: stdout
    mv a1, t2                 # Address of the ASCII digit
    li a2, 1                  # Length of one character
    ecall
    addi sp, sp, 1            # Move stack pointer
    addi t1, t1, -1           # Decrement digit count
    bnez t1, print_digits     # Repeat until all digits printed

    addi sp, sp, 16           # Deallocate stack space
    ret                       # Return from function
