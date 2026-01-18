init_stack_variable:

    # 1 - Ajouter à la pile un espace de 32 + taille octets en modifiant le stack pointer

    # Sauvegarde de l’ancienne valeur de sp
    mv t1, sp

    li t0, 32			# Taille de base du header d’une variable
    li t4, 16
    rem t2, a2, t4			# On aligne la pile sur 16 octets
	add t2, t2, a2			# On aligne la pile sur 16 octets
    add t0, t0, t2			# On obtient le décalage final dans t0

	sub sp, sp, t0			# On bouge le stack pointer

	# 2 - y créer la structure expliquée en 5.2. Variables

	li t0, {VARIABLES_TOTEM}
	sd t0, 0(sp)			# Le TOTEM qui indique qu’on est bien sur une variable
	sw a0, 8(sp)			# Le nom de la variable
	sw a1, 12(sp)			# Le type de la variable
	sd a2, 16(sp)			# La taille de la variable
	sd t1, 24(sp)			# L’adresse vers la prochaine variable dans la pile

    # 3 - Mettre à jour l’adresse dans la variable globale qui pointe vers la première variable de la pile

	# On met à jour la variable globale qui pointe vers la première variable de la pile
	la t0, first_var_in_stack
	sd sp, 0(t0)

	# On met à jour le nombre de variables dans la pile
	la t0, nb_var_in_stack
	ld t1, 0(t0)
	addi t1, t1, 1
	sd t1, 0(t0)

    # 4 - Mettre à jour l’adresse dans la variable globale qui pointe vers la première occurrence de chaque variable dans la pile

    # l’adresse du tableau des premières occurences dans la pile
	la t0, first_stack_var_occurence

	li t2, 8
	mul t1, a0, t2		# On multiplie le numéro de la variable par 8 -> nb d’octets
	add t0, t0, t1		# En décalant du bon nombre d’octets, on obtient la case

	sd sp, 0(t0)		# On met donc à jour la var globale

	# retour
	ret