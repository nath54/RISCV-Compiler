get_var_addr_from_stack:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

    # 1 - Voir dans les variables globales l’adresse dans la pile de la variable demandée

    # l’adresse du tableau des premières occurences dans la pile
	la t0, first_stack_var_occurence

	li t2, 8
	mul t1, a0, t2		# On multiplie le numéro de la variable par 8 -> nb d’octets
	add t0, t0, t1		# En décalant du bon nombre d’octets, on obtient la case
	ld a0, 0(t0)		# On récupère la valeur dans la variable globale

	bne a0, zero, gvafs_lbl_trouve

    # 2 - Si l’adresse dans la variable globale vaut 0(NULL), on renvoie soit une erreur, soit qu’elle n’existe pas

	bne a1, zero, error_var_not_found

    li a1, 0
    j gvafs_lbl_fin

    # 3 - Sinon, on renvoie l’adresse trouvée

	gvafs_lbl_trouve:

	    li a1, 1

	gvafs_lbl_fin:

        # Restauration et retour
        ld ra, 56(sp)
        addi sp, sp, 64
        ret