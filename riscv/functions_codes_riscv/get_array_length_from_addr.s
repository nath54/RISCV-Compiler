get_array_length_from_addr:
get_arr_length_from_addr:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)
	sd a0, 48(sp)
	sd a1, 40(sp)

    # 1 - On vérifie que l’adresse commence bien par un totem, si non -> Erreur

    # On vérifie d’abord que la variable commence bien par un totem
    ld t0, 0(a0)			# On récupère le totem de la variable
    li t1, {VARIABLES_TOTEM}	# On récupère le vrai totem
    bne t0, t1, error_var_totem	# On vérifie que c’est la même valeur, sinon -> erreur

	# 2 - On teste le type de la variable, si pas tableau -> Erreur

	lw t0, 12(a0)			# On récupère le type de la variable
	li t1, 2   			# Type attendu: entier
	bne t0, t1, error_var_is_not_array

    # 3 - On récupère la longueur du tableau avec la taille divisé par 8

    ld t0, 16(a0)			# On récupère la taille de la variable
    li t1, 8
    div a0, t0, t1

    # 4 - On renvoie la valeur

	li t1, 8
	mul t0, a1, t1
	addi t0, t0, 32
	add t0, t0, a0

	ld a0, 0(t0)

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret