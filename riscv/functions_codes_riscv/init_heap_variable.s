init_heap_variable:

    # 0 - Récupérer le pointeur vers le break
    li a7, {SYSCALL_BREAK}	# Syscall number for brk
    li a0, 0   			# Argument: 0 (no change to the break)
    ecall      			# Make the system call
    mv t6, a0  			# Store the current break address in t6

    # 1 - Ajouter au break un espace de 32 + taille octets / modifier le break

    # Sauvegarde de l’ancienne valeur de brk dans t1
    mv t1, t6

    li t0, 32			# Taille de base du header d’une variable
    li t4, 16
    rem t2, a2, t4			# On aligne le brk sur 16 octets
	add t2, t2, a2			# On aligne le brk sur 16 octets
    add t0, t0, t2			# On obtient le décalage final dans t0

	add t6, t6, t0			# On bouge le brk pointer

    mv a0, t6	 		# Argument: New break address
    li a7, {SYSCALL_BREAK}	# Syscall number for brk
    ecall      			# Make the system call

	# 2 - y créer la structure expliquée en 5.2. Variables

	li t0, {VARIABLES_TOTEM}
	sd t0, 0(t1)			# Le TOTEM qui indique qu’on est bien sur une variable
	sw a0, 8(t1)			# Le nom de la variable
	sw a1, 12(t1)			# Le type de la variable
	sd a2, 16(t1)			# La taille de la variable

    la t2, first_var_in_heap
	ld t0, 0(t2)
    sd t0, 24(t1)			# L’adresse vers la prochaine variable dans la pile

    # 3 - Mettre à jour l’adresse dans la variable globale qui pointe vers la première variable du tas

	# On met à jour la variable globale qui pointe vers la première variable de la pile
	sd t1, 0(t2)

	# On met à jour le nombre de variables dans la pile
	la t0, nb_var_in_heap
	ld t3, 0(t0)
	addi t3, t3, 1
	sd t3, 0(t0)

    # 4 - Mettre à jour l’adresse dans la variable globale qui pointe vers chaque variable du tas

    # l’adresse du tableau des premières occurences dans la pile
	la t0, heap_var_addr

	li t2, 8
	mul t3, a0, t2		# On multiplie le numéro de la variable par 8 -> nb d’octets
	add t0, t0, t3		# En décalant du bon nombre d’octets, on obtient la case

	sd t1, 0(t0)		# On met donc à jour la var globale

	# retour
	ret