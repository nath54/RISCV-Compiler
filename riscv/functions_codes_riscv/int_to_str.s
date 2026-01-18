int_to_str:

	addi sp, sp, -32            	# Create space on the stack
	sd ra, 24(sp)               	# Save return address

	li t0, 0                    	# buffer cursor
	mv t1, a3                   	# current reminder
	li t2, 48                   	# '0' in ASCII
	add t3, a2, t2              	# '0' + base in ASCII

    loop_int_to_str:

        rem t4, t1, a2              	# reminder
        div t1, t1, a2              	# division by base

        add t4, t2, t4              	# convert to ASCII

        add t5, a0, t0              	# Getting the adress of the current buffer's character
        sb t4, 0(t5)                	# Storing the new value of the current buffer's character

        addi  t0, t0, 1             	# Increment the buffer's cursor
        bge t0, a1, fin_int_to_str  	# If it reach the end of the buffer, it quits

        beq t1, zero, fin_int_to_str	# If the remainder is at 0, it quits

        j loop_int_to_str           	# Else, everything is right, we redo the loop again

    fin_int_to_str:

        add t5, a0, t0              	# Address of the next buffer position
        sb zero, 0(t5)              	# Null-terminate the string

        addi a1, t0, 0              	# t0 is the cursor's position at the end
        call reverse_buffer         	# Reverse the buffer, because int to str write the number inverted in the buffer

        ld ra, 24(sp)               	# Restore return address
        addi sp, sp, 32             	# Deallocate stack space

        ret                         	# End of the function, returns to ra