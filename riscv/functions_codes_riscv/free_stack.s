free_stack:

    # 1 - Récupérer l’adresse de la variable dans la pile avec la fonction get_var_addr_from_stack (option erreur activée)

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -32
	sd ra, 24(sp)

	sd a0, 8(sp)			# On sauvegarde le nom de la variable

	# Récupérer l’adresse avec get_var_addr
	li a1, 1 			# Option erreur activée
	call get_var_addr_from_stack
    # L’adresse est en a0

    sd a0, 16(sp)			# On sauvegarde l’adresse de la variable

    # 2 - Mettre le type de la variable à 0 = free et son nom à 0 = free

    # On vérifie d’abord que la variable commence bien par un totem
    ld t0, 0(a0)			# On récupère le totem de la variable
    li t1, {VARIABLES_TOTEM}	# On récupère le vrai totem
    bne t0, t1, error_var_totem	# On vérifie que c’est la même valeur, sinon -> erreur

    # On met le type et le nom de la variable à 0 = free
    sw zero, 8(a0)			# Nom de la variable = 0 (variable libérée)
    sw zero, 12(a0)		# Type de la variable = 0 (variable libérée)

    # 3 - Chercher l’adresse de la prochaine occurrence de la variable dans la stack en parcourant la pile depuis son sommet
    # 4 - Et changer la variable globale qui indique l’adresse de la dernière occurrence de la variable dans la pile

    la t0, first_var_in_stack 	# On récupère la variable qui est au sommet de la pile
	sd a0, 8(sp)			# On restaure le nom de la variable supprimée

	la t2, nb_var_in_stack 	# On récupère le nb de variables total dans la pile
	ld t2, 0(t2)			# t2 vaut le nb de var qu’il y a dans la pile

	fs_lbl_while_loop_1:		# Boucle while

        beq t2, zero, fs_lbl_pas_var	# on stop s’il ne reste plus de pile à parcourir


        lw t1, 8(t0)			# On récupère le nom de cette variable
        beq a0, t1, fs_lbl_var 	# Si variable trouvée

        # Sinon, on va chercher à la prochaine adresse
        ld t0, 24(t0)			# on va à la prochaine adresse de var dans la pile
        addi t2, t2, -1		# t2 vaut le nb de var qu’il reste dans la pile non vu
        j fs_lbl_while_loop_1		# Boucle while

    fs_lbl_var:

        # Donc ici, une autre occurrence de cette variable a été trouvée (adresse dans t0), on met donc à jour la variable globale qui pointe vers la dernière occurrence de chaque variable dans la pile

        # l’adresse du tableau des premières occurences dans la pile
        la t4, first_stack_var_occurence

        li t2, 8
        mul t3, a0, t2		# On multiplie le numéro de la variable par 8 -> nb d’octets
        add t4, t4, t3		# En décalant du bon nombre d’octets, on obtient la case

        sd t0, 0(t4)		# On met donc à jour la var globale

        j fs_lbl_while_loop_1_fin	# Fin de cette partie

    fs_lbl_pas_var:

        # Donc ici, AUCUNE autre occurrence de cette variable n’a été trouvée, on met donc à jour la variable globale qui pointe vers la dernière occurrence de chaque variable dans la pile, on met la valeur à 0 (NULL)

        # l’adresse du tableau des premières occurences dans la pile
        la t4, first_stack_var_occurence

        li t2, 8
        mul t3, a0, t2		# On multiplie le numéro de la variable par 8 -> nb d’octets
        add t4, t4, t3		# En décalant du bon nombre d’octets, on obtient la case

        sd zero, 0(t4)		# On met donc à jour la var globale

        j fs_lbl_while_loop_1_fin	# Fin de cette partie

    fs_lbl_while_loop_1_fin:	# Fin de cette partie


        # Restauration de l'adresse de retour et libération de l'espace pile
        ld ra, 24(sp)
        addi sp, sp, 32

        # ⚠️ à partir d’ici : ON VA MODIFIER LA PILE ET POTENTIELLEMENT LUI ENLEVER DES VARIABLES, DONC ON NE TOUCHE PAS À LA PILE POUR AUTRE CHOSE ⚠️

        # 5 - Tant qu’il reste des variables dans la pile et que la première variable de la pile est libre, réduire le sp, et changer la variable globale qui pointe vers le haut de la pile
        la t0, first_var_in_stack 	# On récupère la variable qui est au sommet de la pile

        la t2, nb_var_in_stack 	# On récupère le nb de variables total dans la pile
        ld t2, 0(t2)			# t2 vaut le nb de var qu’il y a dans la pile

        li t4, 0			# Le nb de variables que l’on va enlever de la pile

	fs_lbl_while_loop_2:		# Boucle while

        beq t2, zero, fs_lbl_fin_2	# on stop s’il ne reste plus de pile à parcourir

        lw t1, 8(t0)			# On récupère le nom de cette variable
        bne zero, t1, fs_lbl_fin_2 	# Tant que variable libre trouvée, on peut l’enlever de la pile, mais là, dcp, si elle n’est pas libre, on s’arrête ici

        # Donc si on est là, c’est qu’on va enlever toutes les variables du dessus, on va regarder la variable suivante

        ld t0, 24(t0)			# on va à la prochaine adresse de var dans la pile
        addi t2, t2, -1		# t2 vaut le nb de var qu’il reste dans la pile non vu
        addi t4, t4, 1			# t4 vaut le nb de var qu’on enlève de la pile

        j fs_lbl_while_loop_2		# Boucle while

	fs_lbl_fin_2:

        # On va donc mettre à jour le nouveau pointeur sp (t0):

        mv sp, t0			# On déplace le pointeur sp à sa nouvelle adresse après simplification de la pile

        # Et l’adresse de la variable du sommet de la pile (t0)

        la t2, first_var_in_stack
        sd t0, 0(t2)

        # Et le nombre de variables dans la pile

        la t2, nb_var_in_stack
        ld t3, 0(t2)

        sub t3, t3, t4
        sd t3, 0(t2)

        # retour
        ret