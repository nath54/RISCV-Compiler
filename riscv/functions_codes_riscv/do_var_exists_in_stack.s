do_var_exists_in_stack:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

	sd a0, 48(sp)

    # 1 - On appelle la fonction get_var_addr_from_stack et on renvoie son résultat

    li a1, 0				# Argument: pas d’erreur si var n’existe pas
    call get_var_addr_from_stack
    # Existence en a1

	mv a0, a1

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret