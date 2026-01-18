set_array_value_from_address:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)
	sd a0, 48(sp)
	sd a1, 40(sp)
	sd a2, 32(sp)

    # 1 - On vérifie que l’adresse commence bien par un totem, si non -> Erreur

    # On vérifie d’abord que la variable commence bien par un totem
    ld t0, 0(a0)			# On récupère le totem de la variable
    li t1, {VARIABLES_TOTEM}	# On récupère le vrai totem
    bne t0, t1, error_var_totem	# On vérifie que c’est la même valeur, sinon -> erreur

	# 2 - On teste le type de la variable, si pas tableau -> Erreur

	lw t0, 12(a0)			# On récupère le type de la variable
	li t1, 2   			# Type attendu: entier
	bne t0, t1, error_var_is_not_array

    # 3 - On récupère la longueur du tableau avec get_array_length_from_addr

    call get_array_length_from_addr
    # Résultat en a0

    # 4 - Si l’index demandé est plus grand que la taille du tableau -> Erreur

	bge a1, a0, error_array_index_access

    # 5 - On met la valeur

	ld a0, 48(sp)
	ld a1, 40(sp)
	ld a2, 32(sp)

	li t1, 8
	mul t0, a1, t1
	addi t0, t0, 32
	add t0, t0, a0

	sd a2, 0(t0)

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret