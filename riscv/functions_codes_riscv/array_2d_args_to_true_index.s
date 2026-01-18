array_2d_args_to_true_index:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

    # 1 - Tester si a2 < 0 ou a2 >= a0 ou a3 < 0 ou a3 >= a1 -> Erreur dimensions, accès hors tableau

    blt a2, zero, error_array_dimensions
    bge a2, a0, error_array_dimensions
    blt a3, zero, error_array_dimensions
    bge a3, a1, error_array_dimensions

    # 2 - Renvoyer a2 * a0 + a3

	mul t0, a2, a0
	add t0, t0, a3

	# On renvoie le résultat en a0
	mv a0, t0

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret