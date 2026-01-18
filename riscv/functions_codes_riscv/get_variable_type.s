get_variable_type:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

	sd a0, 48(sp)
	sd a1, 40(sp)

    # 1 - On récupère l’adresse de la variable avec la fonction get_var_addr

    mv a2, a1				# Argument: mode récursif ou pas
    li a1, 1				# Argument: erreur si var n’existe pas
    call get_var_addr
    # Adresse en a0

    # 2 - On renvoie son type avec la fonction get_type_from_addr

	call get_type_from_addr

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret