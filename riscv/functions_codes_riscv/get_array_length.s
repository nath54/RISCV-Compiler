get_array_length:

	# 1 - Récupérer l’adresse avec la fonction get_var_addr (option récursive activée)

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -32
	sd ra, 24(sp)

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

	# 3 - Sinon, on renvoie la taille du tableau avec get_array_length_from_addr

	# Charger la taille à partir de l'adresse
    ld a0, 16(sp)			# On restaure l’adresse de la variable
	call get_array_length_from_addr
    # La taille est en a0

	# Restauration et retour
	ld ra, 24(sp)
	addi sp, sp, 32
	ret