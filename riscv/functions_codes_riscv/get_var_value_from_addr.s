get_var_value_from_addr:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

	sd a0, 48(sp)

    # 1 - On vérifie que l’adresse commence bien par un totem, si non -> Erreur

    # On vérifie d’abord que la variable commence bien par un totem
    ld t0, 0(a0)			# On récupère le totem de la variable
    li t1, {VARIABLES_TOTEM}	# On récupère le vrai totem
    bne t0, t1, error_var_totem	# On vérifie que c’est la même valeur, sinon -> erreur

	# 2 - On teste le type de la variable, si pas entier -> Erreur

	lw t0, 12(a0)			# On récupère le type de la variable
	li t1, 1   			# Type attendu: entier
	bne t0, t1, error_var_is_not_integer

    # 3 - On renvoie la valeur

	ld a0, 32(a0)

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret