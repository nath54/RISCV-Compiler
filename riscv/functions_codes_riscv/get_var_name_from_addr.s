get_var_name_from_addr:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

	sd a0, 48(sp)

    # 1 - On vérifie que l’adresse commence bien par un totem, si non -> Erreur

    # On vérifie d’abord que la variable commence bien par un totem
    ld t0, 0(a0)			# On récupère le totem de la variable
    li t1, {VARIABLES_TOTEM}	# On récupère le vrai totem
    bne t0, t1, error_var_totem	# On vérifie que c’est la même valeur, sinon -> erreur

	# 2 - On renvoie le nom / numéro de la variable

	lw a0, 8(a0)

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret