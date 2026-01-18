set_value:

	# 1 - Récupérer l’adresse avec la fonction get_var_addr (option récursive activée)

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -32
	sd ra, 24(sp)

	sd a0, 0(sp)			# On sauvegarde le nom de la variable
	sd a1, 16(sp)			# On sauvegarde la valeur à mettre dans la variable

	# Récupérer l’adresse avec get_var_addr
	li a1, 0 			# Option erreur désactivée
	li a2, 1 			# Option récursive activée
	call get_var_addr
    # L’adresse est en a0
    # L’existence est est en a1

	sd a0, 8(sp)			# On sauvegarde l’adresse de la variable

	# On  teste l’existence
	bne a0, zero, get_value_label_changer_valeur

	# 2 - Si la variable n’a pas été trouvée, on va créer une variable dans la pile avec init_stack_variable

    get_value_label_variable_existe_pas:

        ld a0, 0(sp)			# On restaure le nom de la variable
        li a1, 1
        li a2, 8
        call init_stack_variable
        # L’adresse est en a0

        sd a0, 8(sp)			# On sauvegarde l’adresse de la variable

    get_value_label_changer_valeur:

        # 3 - Si pas du bon type, on récupère le type avec get_type_from_addr, on renvoie une erreur : ("Error: value is not integer !")

        # Vérification du type (doit être entier)
        ld a0, 8(sp)			# On restaure l’adresse de la variable
        call get_type_from_addr
        # Le type est en a0
        li t2, 1   			# Type attendu: entier
        bne a0, t2, error_value_not_integer

        # 4 - On change ensuite la valeur de la variable avec set_var_value_from_addr

        # Changer la valeur à partir de l'adresse
        ld a0, 8(sp)			# On restaure l’adresse de la variable
        ld a1, 16(sp)			# On restaure la valeur à mettre dans la variable
        call set_value_from_address

        # Restauration et retour
        ld ra, 24(sp)
        addi sp, sp, 32
        ret