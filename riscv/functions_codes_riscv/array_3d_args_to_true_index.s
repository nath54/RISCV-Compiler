array_3d_args_to_true_index:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

    # 1 - Tester si a3 < 0 ou a3 >= a0 ou a4 < 0 ou a4 >= a1 ou a5 < 0 ou a5 >= a2  -> Erreur dimensions, accès hors tableau

    blt a3, zero, error_array_dimensions
    bge a3, a0, error_array_dimensions
    blt a4, zero, error_array_dimensions
    bge a4, a1, error_array_dimensions
    blt a5, zero, error_array_dimensions
    bge a5, a2, error_array_dimensions

    # 2 - Renvoyer a3 * a0 * a1 + a4 * a1 + a5

	mul t0, a1, a0
	mul t0, t0, a3

	mul t1, a4, a1
	add t0, t0, t1

	add t0, t0, a5

	# On renvoie le résultat en a0
	mv a0, t0

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret