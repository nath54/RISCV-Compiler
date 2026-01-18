exit:

    li a7, {SYSCALL_EXIT}			# syscall number for exit
    ecall       				# make the system call

    ret