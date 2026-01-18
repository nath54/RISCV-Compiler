fill_array_from_address:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

    sd a0, 48(sp)			# On sauvegarde l’adresse de la variable
    sd a1, 40(sp)			# On sauvegarde la valeur à mettre
    sd a2, 32(sp)			# On sauvegarde l’idx de début
    sd a3, 24(sp)			# On sauvegarde l’idx de fin (ou -1)

    # 1 - Vérifier si l’adresse commence bien par un totem

    # On vérifie d’abord que la variable commence bien par un totem
    ld t0, 0(a0)			# On récupère le totem de la variable
    li t1, {VARIABLES_TOTEM}	# On récupère le vrai totem
    bne t0, t1, error_var_totem	# On vérifie que c’est la même valeur, sinon -> erreur

    # 2 - Vérifier ensuite le type de la variable
    #-> Si adresse, on re-appelle récursivement cette fonction, et c’est fini
    #	-> Si pas tableau, renvoie erreur ("Error: Tried to set a variable value, but wrong variable type !”)

	# Vérification du type (doit être entier)
	call get_type_from_addr
    # Le type est en a0

	li t2, 3   			# Si type adresse vers stack
    beq a0, t2, fafa_lbl_addr
	li t2, 4   			# Si type adresse vers heap
    beq a0, t2, fafa_lbl_addr

	li t2, 1   			# Type attendu: entier
	beq a0, t2, fafa_lbl_arr	# Si on a un entier, on y va

	# Sinon, si on arrive là, c’est qu’on a un mauvais type
    j error_var_is_not_int

    fafa_lbl_addr:

        ld a0, 48(sp)			# On restaure l’adresse de la variable
        ld a0, 32(a0)			# Argument 0: adresse vers la valeur
        ld a1, 40(sp)			# Argument 1 : la valeur à mettre
        ld a2, 32(sp)			# Argument 2 : l’idx de début
        ld a3, 24(sp)			# Argument 3 : l’idx de fin (ou -1)
        call fill_array_from_address	# Appel récursif

        j fafa_lbl_fin

    fafa_lbl_arr:

        # 3 - On vérifie si la valeur que l’on essaie d’assigner vaut pareil que le totem -> Erreur Overflow

        ld a1, 40(sp)			# On restaure la valeur à mettre

        # Vérification: test de dépassement mémoire de valeur
        li t0, {VARIABLES_TOTEM}
        beq a1, t0, err_value_overflow

        # 4 - Finalement, fait une boucle sur le tableau et on sd la valeur à la bonne adresse

        ld a0, 48(sp)			# On restaure l’adresse de la variable

        # On va récupérer la taille du tableau avec get_array_length_from_addr
        call get_array_length_from_addr
        # On a le résultat en a0

        mv t1, a0			    # t1 contient donc la taille du tableau

        ld a3, 24(sp)			# l’idx de fin (ou -1)

        li t0, -1
        bne a3, t0, fafa_lbl_before_loop

        # Si on est là, c’est que pas de fin de tableau précisée, on va donc mettre a3 à t1
        mv a3, t1

	fafa_lbl_before_loop:

        ld t0, 32(sp)			# l’idx de début

	fafa_lbl_loop:

        bge t0, t1, fafa_lbl_fin
        bge t0, a3, fafa_lbl_fin

        li t3, 8
        mul t2, t0, t3
        addi t2, t2, 32
        add t2, t2, a0

        sd a1, 0(t2)			# On met la valeur dans la variable

        addi t0, t0, 1

        j fafa_lbl_loop

	fafa_lbl_fin:

        # Restauration et retour
        ld ra, 56(sp)
        addi sp, sp, 64
        ret