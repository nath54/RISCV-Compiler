read_int:

	addi sp, sp, -32            	# Create space on the stack
	sd ra, 24(sp)               	# Save return address
	sd a2, 16(sp)               	# Save a2

	# Read user input
	la a1, tmp_buffer     	        # Address of input buffer
	li a2, 64             	        # Length of buffer
	li a7, {SYSCALL_READ}           # Syscall for read
	li a0, 0              	        # File descriptor: stdin
	ecall

	# Convert user input into number
	la a0, tmp_buffer           	# Buffer address
	li a1, 64                   	# Length of buffer
	ld a2, 16(sp)               	# Load a2 from stack, Decimal base
	call str_to_int             	# Call the function to convert the str to int
	# The result is now in a3

	ld ra, 24(sp)               	# Restore return address
	addi sp, sp, 32             	# Deallocate stack space

	ret                         	# End of the function, returning to ra