# Variables globales
.data

	.align 3	# On force l’alignement sur 8 octets
	tmp_buffer:	# Buffer pour les conversions str int / et affichage des entiers
    	.space 64	# 64 octets

	.align 3	# On force l’alignement sur 8 octets
	first_var_in_stack:	# Adresse vers la première variable dans la pile
		.space 8	# 8 octets

	.align 3	# On force l’alignement sur 8 octets
	first_var_in_heap:	# Adresse vers la première variable dans le tas
		.space 8	# 8 octets

	.align 3	# On force l’alignement sur 8 octets
	nb_var_in_stack:	# Nombre de variables dans la pile
		.space 8	# 8 octets

	.align 3	# On force l’alignement sur 8 octets
	nb_var_in_heap:		# Nombre de variables dans le tas
		.space 8	# 8 octets

	.align 3	# On force l’alignement sur 8 octets
	first_stack_var_occurence:	# Adresse de 1ere occurrence de chaque var dans pile
		.space {space_nb_vars}	# 8 octets * nb de variables qu’il y a au total

	.align 3	# On force l’alignement sur 8 octets
	heap_var_addr:	# Adresse de chaque var dans le tas
		.space {space_nb_vars}	# 8 octets * nb de variables qu’il y a au total

	.align 3	# On force l’alignement sur 8 octets
	print_newline:
    	.asciz "\n"
	.align 3	# On force l’alignement sur 8 octets
	print_open_arr:
    	.asciz "["
	.align 3	# On force l’alignement sur 8 octets
	print_close_arr:
    	.asciz "]"
	.align 3	# On force l’alignement sur 8 octets
	print_comma:
    	.asciz ", "
    .align 3	# On force l’alignement sur 8 octets
    print_error:
        .asciz "Une erreur a ete detectee.\nLe programme doit donc s'arreter.\n"
	.align 3	# On force l’alignement sur 8 octets