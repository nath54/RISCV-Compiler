get_value:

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

	# 2 - Si pas du bon type, on récupère le type avec get_type_from_addr, on renvoie une erreur : ("Error: value is not integer !")

	# Vérification du type (doit être entier)
	call get_type_from_addr
    # Le type est en a0
	li t2, 1   			# Type attendu: entier
	bne a0, t2, error_value_not_integer

	# 3 - Sinon, on va renvoyer la valeur, avec get_var_value_from_addr

	# Charger la valeur à partir de l'adresse
    ld a0, 16(sp)			# On restaure l’adresse de la variable
	call get_var_value_from_addr
    # La valeur est en a0

	# Restauration et retour
	ld ra, 24(sp)
	addi sp, sp, 32
	ret