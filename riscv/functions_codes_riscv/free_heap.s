free_heap:

    # 1 - Récupérer l’adresse de la variable dans la pile avec la fonction get_var_addr_from_heap (option erreur activée)

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -32
	sd ra, 24(sp)

	sd a0, 8(sp)			# On sauvegarde le nom de la variable

	# Récupérer l’adresse avec get_var_addr
	li a1, 1 			# Option erreur activée
	call get_var_addr_from_heap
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

    # 3 - Changer la valeur dans la variable globale qui indique l’adresse de la variable dans le heap -> on la met à 0 (NULL)

	ld a0, 8(sp)			# On restaure le nom de la variable

    # l’adresse du tableau des premières occurences dans la pile
	la t4, heap_var_addr

	li t2, 8
	mul t3, a0, t2		# On multiplie le numéro de la variable par 8 -> nb d’octets
	add t4, t4, t3		# En décalant du bon nombre d’octets, on obtient la case

	sd zero, 0(t4)		# On met donc à jour la var globale

    # 4 - Tant qu’il reste des variables dans le tas et que la première variable du tas est libre, réduire le break, et changer la variable globale qui pointe vers le haut du tas

    la t0, first_var_in_heap 	# On récupère la variable qui est au sommet du tas

	la t2, nb_var_in_heap 	# On récupère le nb de variables total dans le tas
	ld t2, 0(t2)			# t2 vaut le nb de var qu’il y a dans le tas

	li t4, 0			# Le nombre de variables que l’on va enlever du tas

	# On charge la valeur actuelle du break (pointeur du bas du tas)
	li a0, 0
	li a7, {SYSCALL_BREAK}
	ecall
	# On a en a0 la valeur actuelle du break

	mv t5, a0			# t5 va contenir en live la nouvelle valeur du break

	fh_lbl_while_loop:		# Boucle while

        beq t2, zero, fh_lbl_fin	# on stop s’il ne reste plus de pile à parcourir

        lw t1, 8(t0)			# On récupère le nom de cette variable
        bne zero, t1, fh_lbl_fin 	# Tant que variable libre trouvée, on peut l’enlever de la pile, mais là, dcp, si elle n’est pas libre, on s’arrête ici

        # Donc si on est là, c’est qu’on va enlever toutes les variables du dessus, on va regarder la variable suivante

        mv t5, t0			# Le break pointe toujours sur le prochain espace vide
        ld t0, 24(t0)			# on va à la prochaine adresse de var dans la pile
        addi t2, t2, -1		# t2 vaut le nb de var qu’il reste dans du tas non vu
        addi t4, t4, 1			# t4 vaut le nb de var qu’on enlève du tas

        j fh_lbl_while_loop		# Boucle while

	fh_lbl_fin:

        # On met à jour la valeur du break (pointeur du bas du tas)
        mv a0, t5
        li a7, {SYSCALL_BREAK}
        ecall

        # Et l’adresse de la variable du sommet du tas(t0)

        la t2, first_var_in_heap
        sd t0, 0(t2)

        # Et le nombre de variables dans la pile

        la t2, nb_var_in_heap
        ld t3, 0(t2)

        sub t3, t3, t4
        sd t3, 0(t2)

        # Restauration de l'adresse de retour et libération de l'espace pile
        ld ra, 24(sp)
        addi sp, sp, 32

        # retour
        ret