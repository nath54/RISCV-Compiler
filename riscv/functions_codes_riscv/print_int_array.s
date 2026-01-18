print_array:
print_int_array:

	# 1 - Récupérer l’adresse avec la fonction get_var_addr (option récursive activée)

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)
    sd a1, 48(sp)			# On sauvegarde l’index où mettre
    sd a2, 40(sp)			# On sauvegarde la valeur à mettre

	# Récupérer l’adresse avec get_var_addr
	li a1, 1 			# Option erreur activée
	li a2, 1 			# Option récursive activée
	call get_var_addr
    # L’adresse est en a0

    sd a0, 32(sp)			# On sauvegarde l’adresse de la variable

	# 2 - Tester le type avec get_type_from_addr, si pas bon type -> Erreur ("Error: variable is not array !")

	# Vérification du type (doit être entier)
	call get_type_from_addr
    # Le type est en a0
	li t2, 2   			# Type attendu: tableau
	bne a0, t2, error_var_is_not_array

	# 3 - Sinon, on récupère la taille du tableau avec get_array_length_from_addr

	# Charger la taille à partir de l'adresse
    ld a0, 32(sp)			# On restaure l’adresse de la variable
	call get_array_length_from_addr
    # La taille est en a0

    sd a0, 24(sp)				# On sauvegarde la taille du tableau

    # 4 - On affiche un crochet [

    la a1, print_open_arr			# Argument: message
    li a2, 1				# Argument: taille du message
    li a0, 1    				# file descriptor 1 (stdout)
    li a7, {SYSCALL_WRITE}		# syscall number for write
    ecall       				# make the system call

    # 5 - On fait une boucle sur la taille de la liste

    li t0, 0				# Index actuel du tableau
    sd t0, 16(sp)				# On sauvegarde l’index du tableau

    pia_lbl_begin_loop:

        ld t1, 24(sp)				# On restaure la taille du tableau

        bge t0, t1, pia_lbl_end_loop		# Test du fin de la boucle

        # 6 - On affiche chaque élément, avec une virgule après

        sd t0, 16(sp)				# On sauvegarde l’index du tableau

        #  On récupère la valeur de l’élément avec la fonction get_array_value_from_addr

        ld a0, 32(sp)				# On restaure l’adresse de la variable
        mv a1, t0				# Argument: index du tableau
        call get_array_value_from_addr

        # On a la valeur en a0

        # On affiche la valeur avec print_int
        mv a3, a0
        call print_int

        ld t0, 16(sp)				# On restaure l’index du tableau
        ld t1, 24(sp)				# On restaure la taille du tableau
        addi t1, t1, -1

        bge t0, t1, pia_lbl_end_loop		# On n’affiche pas la dernière virgule

        # On affiche une virgule et un espace après

        la a1, print_comma			# Argument: message
        li a2, 2				# Argument: taille du message
        li a0, 1    				# file descriptor 1 (stdout)
        li a7, {SYSCALL_WRITE}		# syscall number for write
        ecall       				# make the system call

        # Boucle, élément suivant :
        addi t0, t0, 1
        j pia_lbl_begin_loop

    pia_lbl_end_loop:

        # 7 - On affiche un crochet ]

        la a1, print_close_arr		# Argument: message
        li a2, 1				# Argument: taille du message
        li a0, 1    				# file descriptor 1 (stdout)
        li a7, {SYSCALL_WRITE}		# syscall number for write
        ecall       				# make the system call

        # Restauration et retour
        ld ra, 56(sp)
        addi sp, sp, 64
        ret