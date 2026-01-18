error:

    # 1 - Afficher le message d’erreur

    li a0, 1    				# file descriptor 1 (stdout)
    li a7, {SYSCALL_WRITE}		# syscall number for write
    ecall       				# make the system call

    # 2 - Syscall pour exit avec une valeur de 1

    li a0, 1    				# error code = 1
    li a7, {SYSCALL_EXIT}			# syscall number for exit
    ecall       				# make the system call

	ret