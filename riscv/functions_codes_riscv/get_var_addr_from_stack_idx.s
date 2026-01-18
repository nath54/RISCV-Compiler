
get_var_addr_from_stack_idx:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)
	sd a0, 48(sp)

    # 1 - On fait une boucle, on part de la variable tout en haut de la pile
    # 2 - Il y a une variable globale qui indique le nombre de variable au total dans la pile
    # 3 - Tant que l’on ne trouve pas la variable que l’on cherche, on passe à la variable suivante

    la t0, first_var_in_stack 	# On récupère la variable qui est au sommet de la pile

	la t2, nb_var_in_stack 	# On récupère le nb de variables total dans la pile
	ld t2, 0(t2)			# t2 vaut le nb de var qu’il y a dans la pile

	gvifsi_lbl_while_loop:		# Boucle while

        beq t2, zero, gvifsi_lbl_fin	# on stop s’il ne reste plus de pile à parcourir

        lw t1, 8(t0)			# On récupère le nom de cette variable
        beq a0, t1, gvifs__lbl_bien 	#

        ld t0, 24(t0)			# on va à la prochaine adresse de var dans la pile
        addi t2, t2, -1		# t2 vaut le nb de var qu’il reste dans la pile non vu

        j gvifsi_lbl_while_loop	# Boucle while

	gvifsi_lbl_fin:			# On a trouvé la variable, on renvoie son idx (t2)

	    j error_var_not_found		# Pas trouvé -> Erreur

	gvifs__lbl_bien:		# On a trouvé la variable, on renvoie son idx (t2)

        mv a0, t2

        # Restauration et retour
        ld ra, 56(sp)
        addi sp, sp, 64
        ret