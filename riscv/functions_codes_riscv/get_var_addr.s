get_var_addr:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

    sd a0, 48(sp)			# On sauvegarde le nom de la variable
    sd a1, 40(sp)			# On sauvegarde si erreurs
    sd a2, 32(sp)			# On sauvegarde si suivit d’adresse

    # 1 - Tester avec get_var_addr_from_stack

	li a1, 0			# Argument: pas d’erreurs
    call get_var_addr_from_stack

    # En sortie: a0 = L’adresse de la variable
    #            a1 = L’existence de la variable

    bne a1, zero, gva_lbl_found

    # 2 - Tester avec get_var_addr_from_heap

    ld a0, 48(sp)			# Argument: Le nom de la variable
	li a1, 0			# Argument: pas d’erreurs
    call get_var_addr_from_stack

    # En sortie: a0 = L’adresse de la variable
    #            a1 = L’existence de la variable

    bne a1, zero, gva_lbl_found

    # 3 - Si pas trouvé, renvoyer une erreur ("Error: Variable not found !”)

	# On arrive ici automatiquement si on n’a pas trouvé de variables
	ld a1, 40(sp)			# On restaure si erreurs

	bne a1, zero, error_var_not_found

    # Si pas d’erreurs, on renvoie que variable non trouvée, et on met l’adresse a0 résultat à 0 (NULL)

    li a0, 0
    li a1, 0
    j gva_lbl_fin

    # 4 - Test type -> Si adresse et qu’il faut suivre: tant que c’est adresse, suivre la variable (boucle while)

    gva_lbl_found:

        # Si on arrive ici, c’est qu’on a trouvé une variable, son adresse est dans a0

        ld a2, 32(sp)			# On restaure si suivit d’adresse
        li a1, 1
        bne a2, zero, gva_lbl_fin

        # Si on arrive ici, c’est qu’il faut suivre les pointeurs tant qu’ils pointent sur une adresse ou bien qu’on arrive sur une adresse NULL -> Erreur

        mv t0, a0

	gva_lbl_while_loop:

        mv a0, t0
        call get_type_from_addr
        # Le type est en a0

        li t1, 1			# Type entier
        beq a0, t1, gva_lbl_while_loop_end
        li t1, 2			# Type tableau
        beq a0, t1, gva_lbl_while_loop_end
        li t1, 3			# Type pointeur
        beq a0, t1, gva_lbl_while_loop_addr
        li t1, 4			# Type pointeur
        beq a0, t1, gva_lbl_while_loop_addr

        j error_variable_type

    gva_lbl_while_loop_addr:

        mv a0, t0

        # On récupère l’adresse vers laquelle ils pointent
        lw t0, 12(a0)

        j gva_lbl_while_loop		# Et on passe à l’itération suivante

	gva_lbl_while_loop_end:

        # Si on arrive ici, c’est qu’on a trouvé l’adresse finale (en t0)

        mv a0, t0
        li a1, 1

	gva_lbl_fin:

        # Restauration et retour
        ld ra, 56(sp)
        addi sp, sp, 64
        ret