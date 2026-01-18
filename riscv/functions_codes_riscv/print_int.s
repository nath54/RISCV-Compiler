print_int:

	addi sp, sp, -64            	# Create space on the stack
	sd ra, 32(sp)               	# Save return address
	sd a0, 24(sp)               	# Save a0 register
	sd a1, 16(sp)                	# Save a1 register
	sd a2, 8(sp)                	# Save a2 register
	sd a7, 0(sp)                	# Save a7 register

	la a0, tmp_buffer           	# Tmp Buffer's address (it is meant for that)
	li a1, 64                   	# Length of Tmp Buffer
	li a2, 10                   	# Decimal base

	call int_to_str             	# Converting the int into str, the tmp buffer is now filled with the number

	# Print the buffer
	la a1, tmp_buffer           	# load address of string
	li a2, 64                   	# length of the string
	li a7, {SYSCALL_WRITE}      	# syscall number for write
	li a0, 1                    	# file descriptor 1 (stdout)
	ecall                       	# make the system call

	ld a7, 0(sp)                	# Restore a7 register
	ld a2, 8(sp)                	# Restore a2 register
	ld a1, 16(sp)               	# Restore a1 register
	ld a0, 24(sp)               	# Restore a0 register
	ld ra, 32(sp)               	# Restore return address
	addi sp, sp, 64             	# Deallocate stack space

	ret                         	# End of the function, returns to ra