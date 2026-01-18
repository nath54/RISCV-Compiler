set_array_value:
set_arr_value:

	# 1 - Récupérer l’adresse avec la fonction get_var_addr (option récursive activée)

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -32
	sd ra, 24(sp)
    sd a1, 8(sp)			# On sauvegarde l’index où mettre
    sd a2, 0(sp)			# On sauvegarde la valeur à mettre

	# Récupérer l’adresse avec get_var_addr
	li a1, 1 			# Option erreur activée
	li a2, 1 			# Option récursive activée
	call get_var_addr
    # L’adresse est en a0

    sd a0, 16(sp)			# On sauvegarde l’adresse de la variable

	# 2 - Tester le type avec get_type_from_addr, si pas bon type -> Erreur ("Error: variable is not array !")

	# Vérification du type (doit être entier)
	call get_type_from_addr
    # Le type est en a0
	li t2, 2   			# Type attendu: tableau
	bne a0, t2, error_var_is_not_array

	# 3 - Sinon, on change la valeur à la case demandée avec set_array_value_from_addr

    ld a2, 0(sp)			# On restaure la valeur à mettre

    # Vérification: test de dépassement mémoire de valeur
    li t2, {VARIABLES_TOTEM}
    beq a2, t2, err_value_overflow

	# Charger la valeur à partir de l'adresse
    ld a0, 16(sp)			# On restaure l’adresse de la variable
    ld a1, 8(sp)			# On restaure l’index où mettre
	call set_array_value_from_address

	# Restauration et retour
	ld ra, 24(sp)
	addi sp, sp, 32
	ret