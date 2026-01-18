
# Some settings
    .option pic
    .attribute unaligned_access, 1
    .attribute stack_align, 16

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
		.space 64	# 8 octets * nb de variables qu’il y a au total

	.align 3	# On force l’alignement sur 8 octets
	heap_var_addr:	# Adresse de chaque var dans le tas
		.space 64	# 8 octets * nb de variables qu’il y a au total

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

    .align 3
    print_gv_1:
        .asciz "Ecrivez un entier pour N :\n"

    
    .align 3
    print_gv_2:
        .asciz "Ecrivez un entier pour R :\n"

    
    .align 3
    print_gv_3:
        .asciz "Voici le résultat : "

    
    .align 3
    print_gv_4:
        .asciz "\n"

    
# Entry point
.text
    .global _start

# Main
_start:
    call Main
    call exit


Main:

li a0, 1		# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

mv t6, a0				# Sauvegarde de l’adresse de la variable qui vient d’être créée

# Chargement de la valeur pour l’initialisation de la variable
            
    # (si init_value est un entier)
    li a1, 0			# Argument: Valeur pour la variable
                

mv a0, t6				# Argument: Variable dont on veut mettre la valeur
call set_value_from_address		# Fonction spéciale: variable = value
            


li a0, 2		# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

mv t6, a0				# Sauvegarde de l’adresse de la variable qui vient d’être créée

# Chargement de la valeur pour l’initialisation de la variable
            
    # (si init_value est un entier)
    li a1, 0			# Argument: Valeur pour la variable
                

mv a0, t6				# Argument: Variable dont on veut mettre la valeur
call set_value_from_address		# Fonction spéciale: variable = value
            


la a1, print_gv_1	# Argument: message
li a2, 28		# Argument: taille du message
li a0, 1    				# file descriptor 1 (stdout)
li a7, 64		# syscall number for write
ecall       				# make the system call
            


# On lit la valeur depuis la console
call read_int				# Fonction spéciale: Lire depuis la console
mv a1, a0				# Argument: Valeur pour la variable

# On enregistre ensuite cette valeur dans une variable
li a0, 1		# Argument: Numéro de la variable
call set_value				# Fonction spéciale: variable = value
            


la a1, print_gv_2	# Argument: message
li a2, 28		# Argument: taille du message
li a0, 1    				# file descriptor 1 (stdout)
li a7, 64		# syscall number for write
ecall       				# make the system call
            


# On lit la valeur depuis la console
call read_int				# Fonction spéciale: Lire depuis la console
mv a1, a0				# Argument: Valeur pour la variable

# On enregistre ensuite cette valeur dans une variable
li a0, 2		# Argument: Numéro de la variable
call set_value				# Fonction spéciale: variable = value
            


# Chargement de la valeur pour la taille du tableau
            
# (si arr_size est une chaîne de caractère)
li a0, 1		# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
li t0, 8				# On doit multiplier la taille du tableau par 8
mul a2, a0, t0				# Argument: Taille du tableau en octets
                
mv a3, a2				# Argument: Jusqu'où l’on va remplir le tableau

li a0, 3		# Argument: Variable à créer
li a1, 2				# Argument: Type de la variable
call init_heap_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse du tableau avec la sortie de la fn précédente
li a1, 0				# Argument: La valeur avec laquelle remplir le tableau
li a2, 0				# Argument: à partir d’où on remplit
call fill_array_from_address		# Fonction spéciale: Remplit le tableau
            



# 1 - Préparer les valeurs de sorties de la fonction
            
# Pour i de 0 à nombre de valeurs à retourner

# Il faut vérifier si une variable avec le même nom existe déjà, dans ce cas, il faudra créer un pointeur et pas une vraie variable

# On commence d’abord par vérifier dans la pile

li a0, 3	# Argument: Variable dont on veut vérifier l’existence
li a1, 0				# Argument: Pas d’erreurs
call get_var_addr_from_stack		# Fonction spéciale: Créée variable dans la pile
bne a1, zero, CUSTOM_LABEL_1	# Si pas dans le stack, on teste dans la pile
mv t6, a0

# Là, on doit donc faire un pointeur vers une variable dans la stack

li a0, 3	# Argument: Variable à créer
li a1, 3				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a0, t6				# Argument: Valeur de la variable (on init à 0)
call set_value_from_address		# Fonction spéciale: variable = value

j CUSTOM_LABEL_2

CUSTOM_LABEL_1:

# On vérifie donc dans le tas

li a0, 3	# Argument: Variable dont on veut vérifier l’existence
li a1, 0				# Argument: Pas d’erreurs
call get_var_addr_from_heap		# Fonction spéciale: Créée variable dans la pile
bne a1, zero, CUSTOM_LABEL_3	# Si pas dans le stack, on teste dans la pile
mv t6, a0

# Là, on doit donc faire un pointeur vers une variable dans le tas

li a0, 3	# Argument: Variable à créer
li a1, 4				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a0, t6				# Argument: Valeur de la variable (on init à 0)
call set_value_from_address		# Fonction spéciale: variable = value

j CUSTOM_LABEL_2

CUSTOM_LABEL_3:
li a0, 3	# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
li a1, 0				# Argument: Valeur de la variable (on init à 0)
call set_value_from_address		# Fonction spéciale: variable = value

CUSTOM_LABEL_2:
                
# 2 - Sauvegarder ".sp_before_fn" et ".ra" dans la pile

# Sauvegarde de sp:

li a0, 4	# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a1, sp				# Argument: Valeur de la variable
call set_value_from_address		# Fonction spéciale: variable = value

# Sauvegarde de ra:

li a0, 5		# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a1, sp				# Argument: Valeur de la variable
call set_value_from_address		# Fonction spéciale: variable = value

# 3 - Charger tous les arguments dans la pile
            
# Pour i de 0 à nombre de valeurs en entrée

# Chargement de la valeur pour l’initialisation de la variable
                
# (si input_values[i] est une chaîne de caractère)
li a0, 1	# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t6, a0				# Argument: Valeur pour la variable
                    
li a0, 1	# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a1, t6				# Argument: Valeur de la variable
call set_value_from_address		# Fonction spéciale: variable = value

# Pour i de 0 à nombre de valeurs en entrée

# Chargement de la valeur pour l’initialisation de la variable
                
# (si input_values[i] est une chaîne de caractère)
li a0, 2	# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t6, a0				# Argument: Valeur pour la variable
                    
li a0, 2	# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a1, t6				# Argument: Valeur de la variable
call set_value_from_address		# Fonction spéciale: variable = value

# Pour i de 0 à nombre de valeurs en entrée

# Chargement de la valeur pour l’initialisation de la variable
                
# (si input_values[i] est une chaîne de caractère)
li a0, 3	# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t6, a0				# Argument: Valeur pour la variable
                    
li a0, 3	# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a1, t6				# Argument: Valeur de la variable
call set_value_from_address		# Fonction spéciale: variable = value

# 4 - Faire l’appel la fonction

call fonctionA
            



# 1 - Préparer les valeurs de sorties de la fonction
            
# 2 - Sauvegarder ".sp_before_fn" et ".ra" dans la pile

# Sauvegarde de sp:

li a0, 4	# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a1, sp				# Argument: Valeur de la variable
call set_value_from_address		# Fonction spéciale: variable = value

# Sauvegarde de ra:

li a0, 5		# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a1, sp				# Argument: Valeur de la variable
call set_value_from_address		# Fonction spéciale: variable = value

# 3 - Charger tous les arguments dans la pile
            
# Pour i de 0 à nombre de valeurs en entrée

# Chargement de la valeur pour l’initialisation de la variable
                
# (si input_values[i] est une chaîne de caractère)
li a0, 3	# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t6, a0				# Argument: Valeur pour la variable
                    
li a0, 3	# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a1, t6				# Argument: Valeur de la variable
call set_value_from_address		# Fonction spéciale: variable = value

# 4 - Faire l’appel la fonction

call fonctionB
            


# 1 variable par 1 variable si tableau de variables à libérer : variable str dans var_name
li a0, 3		# Argument: Numéro de la variable à libérer
call free_heap				# Fonction spéciale: Libère la variable dans le tas
            


# 1 variable par 1 variable si tableau de variables à libérer : variable str dans var_name
li a0, 2		# Argument: Numéro de la variable à libérer
call free_stack			# Fonction spéciale: Libère la variable dans le tas
            


# 1 variable par 1 variable si tableau de variables à libérer : variable str dans var_name
li a0, 1		# Argument: Numéro de la variable à libérer
call free_stack			# Fonction spéciale: Libère la variable dans le tas
            


# Chargement de la valeur pour le code d’exit du programme
            
# (si code_de_sortie est un entier)
li a0, 0		# Argument: Valeur pour la variable
                

call exit				# Fonction spéciale: on récup le type de la variable
            




fonctionA:

li a0, 6		# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

mv t6, a0				# Sauvegarde de l’adresse de la variable qui vient d’être créée

# Chargement de la valeur pour l’initialisation de la variable
            
    # (si init_value est un entier)
    li a1, 0			# Argument: Valeur pour la variable
                

mv a0, t6				# Argument: Variable dont on veut mettre la valeur
call set_value_from_address		# Fonction spéciale: variable = value
            

L1:


# Chargement de la valeur 1
            
# (si value_1 est une chaîne de caractère)
li a0, 6		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                

# Chargement de la valeur 2
            
# (si value_2 est une chaîne de caractère)
li a0, 1		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t1, a0				# le registre a0 contiendra la valeur récupérée
                
# (si condition est `>=` )
bge t0, t1, L2
                


# Chargement de la valeur 1
            
# (si value_1 est une chaîne de caractère)
li a0, 2		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                

# Chargement de la valeur 2
            
    # (si value_2 est un entier)
    li t1, 2			# On charge immédiatement la valeur
                

# Vérification: test de division par 0
beq t1, zero, err_div_by_0

# Opération arithmétique
rem a1, t0, t1				# Argument: Valeur de la variable

# Changement de la valeur de la variable / Création d’une nouvelle variable dans la pile
li a0, 7	# Argument: Variable dont on change la valeur
call set_value				# Fonction spéciale: Changer/Créer une variable
            



# Chargement de la valeur 1
            
# (si value_1 est une chaîne de caractère)
li a0, 7		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                

# Chargement de la valeur 2
            
# (si value_2 est un entier)
li t1, 0			# On charge immédiatement la valeur
                
# (si condition est `==` )
beq t0, t1, L3
                
# (si LABEL_FAILURE )
j L4
                

L3:

# Chargement de la valeur 1
            
# (si value_1 est une chaîne de caractère)
li a0, 2		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                

# Chargement de la valeur 2
            
    # (si value_2 est un entier)
    li t1, 2			# On charge immédiatement la valeur
                
# Vérification: test de division par 0
beq t1, zero, err_div_by_0

# Opération arithmétique
div a1, t0, t1				# On prépare l’argument a1 pour la fonction spéciale

#
li a0, 2	# On prépare l’argument a0 pour la fonction spéciale
call set_value				# Fonction spéciale: variable = value
            

j L5

L4:

# Chargement de la valeur 1
            
# (si value_1 est une chaîne de caractère)
li a0, 2		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                

# Chargement de la valeur 2
            
    # (si value_2 est un entier)
    li t1, 3			# On charge immédiatement la valeur
                
# Opération arithmétique
mul a1, t0, t1				# On prépare l’argument a1 pour la fonction spéciale

# On met bien la variable voulue à la bonne valeur
li a0, 2	# On prépare l’argument a0 pour la fonction spéciale
call set_value				# Fonction spéciale: variable = value
            


# Chargement de la valeur 1
            
# (si value_1 est une chaîne de caractère)
li a0, 2		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                

# Chargement de la valeur 2
            
    # (si value_2 est un entier)
    li t1, 1			# On charge immédiatement la valeur
                
# Opération arithmétique
add a1, t0, t1				# On prépare l’argument a1 pour la fonction spéciale

#
li a0, 2	# On prépare l’argument a0 pour la fonction spéciale
call set_value				# Fonction spéciale
            

L5:

# Calcul du vrai index du tableau (d’ailleurs, ici, ce n’est pas que des li, mais aussi des get_value, mais ils ne sont pas mis ici par soucis de clarté et de simplification du code)
            
# (si c’est un tableau avec accès avec 1 dimension ?)
                
# (si value est une chaîne de caractère)
li a0, 1		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
                
# Arrivé ici, le registre a0 doit mainte de la valeur du la vrai index du tableau voulue

# On va donc changer la valeur du tableau
mv a1, a0				# Argument: Index du tableau
li a0, 3	# Argument: Numéro de la variable de type tableau
mv a2, t6				# Argument: Valeur à mettre à la case voulue du tableau
call set_arr_value			# Fonction spéciale: Met une valeur à la case d’un tableau
            


# Chargement de la valeur 1
            
# (si value_1 est une chaîne de caractère)
li a0, 6		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                

# Chargement de la valeur 2
            
    # (si value_2 est un entier)
    li t1, 1			# On charge immédiatement la valeur
                
# Opération arithmétique
add a1, t0, t1				# On prépare l’argument a1 pour la fonction spéciale

#
li a0, 6	# On prépare l’argument a0 pour la fonction spéciale
call set_value				# Fonction spéciale
            

j L1

L2:


# 1 - Pour chacune des variables à retourner:
# A . Si même nom local que var de sortiet, il n’y a rien à faire
# B . Sinon, copier la variable locale vers la variable de retour prévue

# Pour i de 0 à nombre de valeurs à retourner

# Comment récupérer le nom de la variable de sortie ? Par son index et grâce à la pile
li a0, 4	# Argument: variable dont on veut la valeur
call get_var_idx_from_stack		# Fonction spéciale: récupère l’index de la variable
mv t6, a0				# On a maintenant la référence qu’il nous faut

li t0, 1
sub a0, t6, t0				# Argument: idx pour la variable que l’on souhaite
call get_var_addr_from_stack_idx	# Fonction spéciale: récupère l’addr depuis l’idx
mv t6, a0				# Copie de l’adresse, on en aura potentiellement besoin plus tard

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
call get_var_name_from_addr		# Fonction spéciale: le nom de var depuis l’addr

li t0, 3
beq a0, t0, CUSTOM_LABEL_4

# Donc si on est là, c’est qu’il faut faire la copie, les variables n’ont pas le même nom

# On va donc récupérer la valeur à copier
li a0, 3
call get_value				# Fonction spéciale: le nom de var depuis l’addr

mv a1, a0				# Argument: valeur à assigner
mv a0, t6				# Argument: adresse de la variable
call set_value_from_address		# Fonction spéciale: le nom de var depuis l’addr

CUSTOM_LABEL_4:
                
# 2 - Récupérer ".sp_before_fn" et ".ra" de la pile
# 3 - Mettre sp à la valeur de ".sp_before_fn" et ra à la valeurs de ".ra"

li a0, 4	# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv sp, a0				# On reset sp

li a0, 5		# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv ra, a0				# On reset sp

# 4 - Sortir de la fonction

ret					# On sort de la fonction, pc revient vers ra
            




fonctionB:

la a1, print_gv_3	# Argument: message
li a2, 20		# Argument: taille du message
li a0, 1    				# file descriptor 1 (stdout)
li a7, 64		# syscall number for write
ecall       				# make the system call
            


# On va récupérer le type de cette variable
li a0, 3		# Argument: Numéro de la variable
li a1, 1				# Argument: On fait les récursions, on veut que type valeur finale
call get_variable_type		# Fonction spéciale: on récup le type de la variable

# Selon le type de la variable, différents comportements:

li t0, 1
bne a1, t0, CUSTOM_LABEL_5

# Si la variable est de type entier

li a0, 3		# Argument: Numéro de la variable
call print_int				# Fonction spéciale: affichage d’un entier

j CUSTOM_LABEL_6				# Fin de si variable est entier

CUSTOM_LABEL_5:
li t0, 2
bne a1, t0, CUSTOM_LABEL_6			# Problème type var, on n’affiche rien.

# Sinon si la variable est de type tableau

li a0, 3		# Argument: Numéro de la variable
call print_int_array			# Fonction spéciale: affichage d’un entier

CUSTOM_LABEL_6:

# Fin de ce bout de code, on passe à l’instruction suivante
            


la a1, print_gv_4	# Argument: message
li a2, 2		# Argument: taille du message
li a0, 1    				# file descriptor 1 (stdout)
li a7, 64		# syscall number for write
ecall       				# make the system call
            



# 1 - Pour chacune des variables à retourner:
# A . Si même nom local que var de sortiet, il n’y a rien à faire
# B . Sinon, copier la variable locale vers la variable de retour prévue

# 2 - Récupérer ".sp_before_fn" et ".ra" de la pile
# 3 - Mettre sp à la valeur de ".sp_before_fn" et ra à la valeurs de ".ra"

li a0, 4	# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv sp, a0				# On reset sp

li a0, 5		# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv ra, a0				# On reset sp

# 4 - Sortir de la fonction

ret					# On sort de la fonction, pc revient vers ra
            




get_var_value_from_addr:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

	sd a0, 48(sp)

    # 1 - On vérifie que l’adresse commence bien par un totem, si non -> Erreur

    # On vérifie d’abord que la variable commence bien par un totem
    ld t0, 0(a0)			# On récupère le totem de la variable
    li t1, 9223372036854775807	# On récupère le vrai totem
    bne t0, t1, error_var_totem	# On vérifie que c’est la même valeur, sinon -> erreur

	# 2 - On teste le type de la variable, si pas entier -> Erreur

	lw t0, 12(a0)			# On récupère le type de la variable
	li t1, 1   			# Type attendu: entier
	bne t0, t1, error_var_is_not_integer

    # 3 - On renvoie la valeur

	ld a0, 32(a0)

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret



set_array_value:
set_arr_value:

	# 1 - Récupérer l’adresse avec la fonction get_var_addr (option récursive activée)

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -32
	sd ra, 24(sp)
    sd a1, 8(sp)			# On sauvegarde l’index où mettre
    sd a2, 0(sp)			# On sauvegarde la valeur à mettre

	# Récupérer l’adresse avec get_var_addr
	li a1, 1 			# Option erreur activée
	li a2, 1 			# Option récursive activée
	call get_var_addr
    # L’adresse est en a0

    sd a0, 16(sp)			# On sauvegarde l’adresse de la variable

	# 2 - Tester le type avec get_type_from_addr, si pas bon type -> Erreur ("Error: variable is not array !")

	# Vérification du type (doit être entier)
	call get_type_from_addr
    # Le type est en a0
	li t2, 2   			# Type attendu: tableau
	bne a0, t2, error_var_is_not_array

	# 3 - Sinon, on change la valeur à la case demandée avec set_array_value_from_addr

    ld a2, 0(sp)			# On restaure la valeur à mettre

    # Vérification: test de dépassement mémoire de valeur
    li t2, 9223372036854775807
    beq a2, t2, err_value_overflow

	# Charger la valeur à partir de l'adresse
    ld a0, 16(sp)			# On restaure l’adresse de la variable
    ld a1, 8(sp)			# On restaure l’index où mettre
	call set_array_value_from_address

	# Restauration et retour
	ld ra, 24(sp)
	addi sp, sp, 32
	ret



get_variable_type:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

	sd a0, 48(sp)
	sd a1, 40(sp)

    # 1 - On récupère l’adresse de la variable avec la fonction get_var_addr

    mv a2, a1				# Argument: mode récursif ou pas
    li a1, 1				# Argument: erreur si var n’existe pas
    call get_var_addr
    # Adresse en a0

    # 2 - On renvoie son type avec la fonction get_type_from_addr

	call get_type_from_addr

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret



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

	li t0, 9223372036854775807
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



get_array_value:

	# 1 - Récupérer l’adresse avec la fonction get_var_addr (option récursive activée)

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -32
	sd ra, 24(sp)

	# Récupérer l’adresse avec get_var_addr
	li a1, 1 			# Option erreur activée
	li a2, 1 			# Option récursive activée
	call get_var_addr
    # L’adresse est en a0

    sd a0, 16(sp)			# On sauvegarde l’adresse de la variable

	# 2 - Tester le type avec get_type_from_addr, si pas bon type -> Erreur ("Error: variable is not array !")

	# Vérification du type (doit être entier)
	call get_type_from_addr
    # Le type est en a0
	li t2, 2   			# Type attendu: tableau
	bne a0, t2, error_var_is_not_array

	# 3 - Sinon, on renvoie la valeur avec get_array_value_from_addr

	# Charger la valeur à partir de l'adresse
    ld a0, 16(sp)			# On restaure l’adresse de la variable
	call get_array_value_from_addr
    # La valeur est en a0

	# Restauration et retour
	ld ra, 24(sp)
	addi sp, sp, 32
	ret



exit:

    li a7, 93			# syscall number for exit
    ecall       				# make the system call

    ret



get_var_idx_from_stack:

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

	gvifs_lbl_while_loop:		# Boucle while

        beq t2, zero, gvifs_lbl_fin	# on stop s’il ne reste plus de pile à parcourir

        lw t1, 8(t0)			# On récupère le nom de cette variable
        beq a0, t1, gvifs_lbl_bien 	#

        ld t0, 24(t0)			# on va à la prochaine adresse de var dans la pile
        addi t2, t2, -1		# t2 vaut le nb de var qu’il reste dans la pile non vu

        j gvifs_lbl_while_loop	# Boucle while

	gvifs_lbl_fin:			# On a trouvé la variable, on renvoie son idx (t2)

    	j error_var_not_found		# Pas trouvé -> Erreur

	gvifs_lbl_bien:		# On a trouvé la variable, on renvoie son idx (t2)

        mv a0, t2

        # Restauration et retour
        ld ra, 56(sp)
        addi sp, sp, 64
        ret



get_array_length_from_addr:
get_arr_length_from_addr:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)
	sd a0, 48(sp)
	sd a1, 40(sp)

    # 1 - On vérifie que l’adresse commence bien par un totem, si non -> Erreur

    # On vérifie d’abord que la variable commence bien par un totem
    ld t0, 0(a0)			# On récupère le totem de la variable
    li t1, 9223372036854775807	# On récupère le vrai totem
    bne t0, t1, error_var_totem	# On vérifie que c’est la même valeur, sinon -> erreur

	# 2 - On teste le type de la variable, si pas tableau -> Erreur

	lw t0, 12(a0)			# On récupère le type de la variable
	li t1, 2   			# Type attendu: entier
	bne t0, t1, error_var_is_not_array

    # 3 - On récupère la longueur du tableau avec la taille divisé par 8

    ld t0, 16(a0)			# On récupère la taille de la variable
    li t1, 8
    div a0, t0, t1

    # 4 - On renvoie la valeur

	li t1, 8
	mul t0, a1, t1
	addi t0, t0, 32
	add t0, t0, a0

	ld a0, 0(t0)

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret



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



print_array:
print_int_array:

	# 1 - Récupérer l’adresse avec la fonction get_var_addr (option récursive activée)

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)
    sd a1, 48(sp)			# On sauvegarde l’index où mettre
    sd a2, 40(sp)			# On sauvegarde la valeur à mettre

	# Récupérer l’adresse avec get_var_addr
	li a1, 1 			# Option erreur activée
	li a2, 1 			# Option récursive activée
	call get_var_addr
    # L’adresse est en a0

    sd a0, 32(sp)			# On sauvegarde l’adresse de la variable

	# 2 - Tester le type avec get_type_from_addr, si pas bon type -> Erreur ("Error: variable is not array !")

	# Vérification du type (doit être entier)
	call get_type_from_addr
    # Le type est en a0
	li t2, 2   			# Type attendu: tableau
	bne a0, t2, error_var_is_not_array

	# 3 - Sinon, on récupère la taille du tableau avec get_array_length_from_addr

	# Charger la taille à partir de l'adresse
    ld a0, 32(sp)			# On restaure l’adresse de la variable
	call get_array_length_from_addr
    # La taille est en a0

    sd a0, 24(sp)				# On sauvegarde la taille du tableau

    # 4 - On affiche un crochet [

    la a1, print_open_arr			# Argument: message
    li a2, 1				# Argument: taille du message
    li a0, 1    				# file descriptor 1 (stdout)
    li a7, 64		# syscall number for write
    ecall       				# make the system call

    # 5 - On fait une boucle sur la taille de la liste

    li t0, 0				# Index actuel du tableau
    sd t0, 16(sp)				# On sauvegarde l’index du tableau

    pia_lbl_begin_loop:

        ld t1, 24(sp)				# On restaure la taille du tableau

        bge t0, t1, pia_lbl_end_loop		# Test du fin de la boucle

        # 6 - On affiche chaque élément, avec une virgule après

        sd t0, 16(sp)				# On sauvegarde l’index du tableau

        #  On récupère la valeur de l’élément avec la fonction get_array_value_from_addr

        ld a0, 32(sp)				# On restaure l’adresse de la variable
        mv a1, t0				# Argument: index du tableau
        call get_array_value_from_addr

        # On a la valeur en a0

        # On affiche la valeur avec print_int
        mv a3, a0
        call print_int

        ld t0, 16(sp)				# On restaure l’index du tableau
        ld t1, 24(sp)				# On restaure la taille du tableau
        addi t1, t1, -1

        bge t0, t1, pia_lbl_end_loop		# On n’affiche pas la dernière virgule

        # On affiche une virgule et un espace après

        la a1, print_comma			# Argument: message
        li a2, 2				# Argument: taille du message
        li a0, 1    				# file descriptor 1 (stdout)
        li a7, 64		# syscall number for write
        ecall       				# make the system call

        # Boucle, élément suivant :
        addi t0, t0, 1
        j pia_lbl_begin_loop

    pia_lbl_end_loop:

        # 7 - On affiche un crochet ]

        la a1, print_close_arr		# Argument: message
        li a2, 1				# Argument: taille du message
        li a0, 1    				# file descriptor 1 (stdout)
        li a7, 64		# syscall number for write
        ecall       				# make the system call

        # Restauration et retour
        ld ra, 56(sp)
        addi sp, sp, 64
        ret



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
    li t1, 9223372036854775807	# On récupère le vrai totem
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



int_to_str:

	addi sp, sp, -32            	# Create space on the stack
	sd ra, 24(sp)               	# Save return address

	li t0, 0                    	# buffer cursor
	mv t1, a3                   	# current reminder
	li t2, 48                   	# '0' in ASCII
	add t3, a2, t2              	# '0' + base in ASCII

    loop_int_to_str:

        rem t4, t1, a2              	# reminder
        div t1, t1, a2              	# division by base

        add t4, t2, t4              	# convert to ASCII

        add t5, a0, t0              	# Getting the adress of the current buffer's character
        sb t4, 0(t5)                	# Storing the new value of the current buffer's character

        addi  t0, t0, 1             	# Increment the buffer's cursor
        bge t0, a1, fin_int_to_str  	# If it reach the end of the buffer, it quits

        beq t1, zero, fin_int_to_str	# If the remainder is at 0, it quits

        j loop_int_to_str           	# Else, everything is right, we redo the loop again

    fin_int_to_str:

        add t5, a0, t0              	# Address of the next buffer position
        sb zero, 0(t5)              	# Null-terminate the string

        addi a1, t0, 0              	# t0 is the cursor's position at the end
        call reverse_buffer         	# Reverse the buffer, because int to str write the number inverted in the buffer

        ld ra, 24(sp)               	# Restore return address
        addi sp, sp, 32             	# Deallocate stack space

        ret                         	# End of the function, returns to ra



get_array_length:

	# 1 - Récupérer l’adresse avec la fonction get_var_addr (option récursive activée)

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -32
	sd ra, 24(sp)

	# Récupérer l’adresse avec get_var_addr
	li a1, 1 			# Option erreur activée
	li a2, 1 			# Option récursive activée
	call get_var_addr
    # L’adresse est en a0

	sd a0, 16(sp)			# On sauvegarde l’adresse de la variable

	# 2 - Tester le type avec get_type_from_addr, si pas bon type -> Erreur ("Error: variable is not array !")

	# Vérification du type (doit être entier)
	call get_type_from_addr
    # Le type est en a0
	li t2, 2   			# Type attendu: tableau
	bne a0, t2, error_var_is_not_array

	# 3 - Sinon, on renvoie la taille du tableau avec get_array_length_from_addr

	# Charger la taille à partir de l'adresse
    ld a0, 16(sp)			# On restaure l’adresse de la variable
	call get_array_length_from_addr
    # La taille est en a0

	# Restauration et retour
	ld ra, 24(sp)
	addi sp, sp, 32
	ret



print_int:

	addi sp, sp, -64            	# Create space on the stack
	sd ra, 32(sp)               	# Save return address
	sd a0, 24(sp)               	# Save a0 register
	sd a1, 16(sp)                	# Save a1 register
	sd a2, 8(sp)                	# Save a2 register
	sd a7, 0(sp)                	# Save a7 register

	la a0, tmp_buffer           	# Tmp Buffer's address (it is meant for that)
	li a1, 64                   	# Length of Tmp Buffer
	li a2, 10                   	# Decimal base

	call int_to_str             	# Converting the int into str, the tmp buffer is now filled with the number

	# Print the buffer
	la a1, tmp_buffer           	# load address of string
	li a2, 64                   	# length of the string
	li a7, 64      	# syscall number for write
	li a0, 1                    	# file descriptor 1 (stdout)
	ecall                       	# make the system call

	ld a7, 0(sp)                	# Restore a7 register
	ld a2, 8(sp)                	# Restore a2 register
	ld a1, 16(sp)               	# Restore a1 register
	ld a0, 24(sp)               	# Restore a0 register
	ld ra, 32(sp)               	# Restore return address
	addi sp, sp, 64             	# Deallocate stack space

	ret                         	# End of the function, returns to ra



set_value_from_address:

    # Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)
    sd a0, 48(sp)			# On sauvegarde l’adresse de la variable
    sd a1, 40(sp)			# On sauvegarde la valeur à mettre

    # 1 - Vérifier si l’adresse commence bien par un totem

    # On vérifie d’abord que la variable commence bien par un totem
    ld t0, 0(a0)			# On récupère le totem de la variable
    li t1, 9223372036854775807	# On récupère le vrai totem
    bne t0, t1, error_var_totem	# On vérifie que c’est la même valeur, sinon -> erreur

    # 2 - Vérifier ensuite le type de la variable
    # -> Si adresse, on re-appelle récursivement cette fonction, et c’est fini
    #	-> Si pas valeur, renvoie erreur ("Error: Tried to set a variable value, but wrong variable type !”)

	# Vérification du type (doit être entier)
	call get_type_from_addr
    # Le type est en a0

	li t2, 3   			# Si type adresse vers stack
    beq a0, t2, svfa_lbl_addr
	li t2, 4   			# Si type adresse vers heap
    beq a0, t2, svfa_lbl_addr

	li t2, 1   			# Type attendu: entier
	beq a0, t2, svfa_lbl_value	# Si on a un entier, on y va

	# Sinon, si on arrive là, c’est qu’on a un mauvais type
    j error_var_is_not_int

    svfa_lbl_addr:

        ld a0, 48(sp)			# On restaure l’adresse de la variable
        ld a0, 32(a0)			# Argument 0: adresse vers la valeur
        ld a1, 40(sp)			# Argument 1 : la valeur à mettre
        call set_value_from_address	# Appel récursif

        j svfa_lbl_fin

    svfa_lbl_value:

        # 3 - On vérifie si la valeur que l’on essaie d’assigner vaut pareil que le totem -> Erreur Overflow

        ld a1, 40(sp)			# On restaure la valeur à mettre

        # Vérification: test de dépassement mémoire de valeur
        li t0, 9223372036854775807
        beq a1, t0, err_value_overflow

        # 4 - Finalement, on sd la valeur à la bonne adresse

        ld a0, 48(sp)			# On restaure l’adresse de la variable
        sd a1, 32(a0)			# On met la valeur dans la variable

    svfa_lbl_fin:

        # Restauration et retour
        ld ra, 56(sp)
        addi sp, sp, 64
        ret



init_heap_variable:

    # 0 - Récupérer le pointeur vers le break
    li a7, 9	# Syscall number for brk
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
    li a7, 9	# Syscall number for brk
    ecall      			# Make the system call

	# 2 - y créer la structure expliquée en 5.2. Variables

	li t0, 9223372036854775807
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



get_array_value_from_addr:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)
	sd a0, 48(sp)
	sd a1, 40(sp)

    # 1 - On vérifie que l’adresse commence bien par un totem, si non -> Erreur

    # On vérifie d’abord que la variable commence bien par un totem
    ld t0, 0(a0)			# On récupère le totem de la variable
    li t1, 9223372036854775807	# On récupère le vrai totem
    bne t0, t1, error_var_totem	# On vérifie que c’est la même valeur, sinon -> erreur

	# 2 - On teste le type de la variable, si pas tableau -> Erreur

	lw t0, 12(a0)			# On récupère le type de la variable
	li t1, 2   			# Type attendu: entier
	bne t0, t1, error_var_is_not_array

    # 3 - On récupère la longueur du tableau avec get_array_length_from_addr

    call get_array_length_from_addr
    # Résultat en a0

    # 4 - Si l’index demandé est plus grand que la taille du tableau -> Erreur

	bge a1, a0, error_array_index_access

    # 5 - On renvoie la valeur

	ld a0, 48(sp)

	li t1, 8
	mul t0, a1, t1
	addi t0, t0, 32
	add t0, t0, a0

	ld a0, 0(t0)

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret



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



get_type_from_addr:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

	sd a0, 48(sp)

    # 1 - On vérifie que l’adresse commence bien par un totem, si non -> Erreur

    # On vérifie d’abord que la variable commence bien par un totem
    ld t0, 0(a0)			# On récupère le totem de la variable
    li t1, 9223372036854775807	# On récupère le vrai totem
    bne t0, t1, error_var_totem	# On vérifie que c’est la même valeur, sinon -> erreur

	# 2 - On renvoie le nom / numéro de la variable

	lw a0, 12(a0)

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret



get_var_addr_from_heap:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

    # 1 - Voir dans les variables globales l’adresse dans le heap de la variable demandée

    # l’adresse du tableau des premières occurences dans la pile
	la t0, heap_var_addr

	li t2, 8
	mul t1, a0, t2		# On multiplie le numéro de la variable par 8 -> nb d’octets
	add t0, t0, t1		# En décalant du bon nombre d’octets, on obtient la case

	ld a0, 0(t0)		# On récupère la valeur dans la variable globale

	bne a0, zero, gvafh_lbl_trouve

    # 2 - Si l’adresse dans la variable globale vaut 0(NULL), on renvoie soit une erreur, soit qu’elle n’existe pas

	bne a1, zero, error_var_not_found

    li a1, 0
    j gvafh_lbl_fin

    # 3 - Sinon, on renvoie l’adresse trouvée

	gvafh_lbl_trouve:

	    li a1, 1

	gvafh_lbl_fin:

        # Restauration et retour
        ld ra, 56(sp)
        addi sp, sp, 64
        ret



do_var_exists_in_stack:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

	sd a0, 48(sp)

    # 1 - On appelle la fonction get_var_addr_from_stack et on renvoie son résultat

    li a1, 0				# Argument: pas d’erreur si var n’existe pas
    call get_var_addr_from_stack
    # Existence en a1

	mv a0, a1

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret



array_2d_args_to_true_index:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

    # 1 - Tester si a2 < 0 ou a2 >= a0 ou a3 < 0 ou a3 >= a1 -> Erreur dimensions, accès hors tableau

    blt a2, zero, error_array_dimensions
    bge a2, a0, error_array_dimensions
    blt a3, zero, error_array_dimensions
    bge a3, a1, error_array_dimensions

    # 2 - Renvoyer a2 * a0 + a3

	mul t0, a2, a0
	add t0, t0, a3

	# On renvoie le résultat en a0
	mv a0, t0

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret



get_var_name_from_addr:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

	sd a0, 48(sp)

    # 1 - On vérifie que l’adresse commence bien par un totem, si non -> Erreur

    # On vérifie d’abord que la variable commence bien par un totem
    ld t0, 0(a0)			# On récupère le totem de la variable
    li t1, 9223372036854775807	# On récupère le vrai totem
    bne t0, t1, error_var_totem	# On vérifie que c’est la même valeur, sinon -> erreur

	# 2 - On renvoie le nom / numéro de la variable

	lw a0, 8(a0)

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret



set_array_value_from_address:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)
	sd a0, 48(sp)
	sd a1, 40(sp)
	sd a2, 32(sp)

    # 1 - On vérifie que l’adresse commence bien par un totem, si non -> Erreur

    # On vérifie d’abord que la variable commence bien par un totem
    ld t0, 0(a0)			# On récupère le totem de la variable
    li t1, 9223372036854775807	# On récupère le vrai totem
    bne t0, t1, error_var_totem	# On vérifie que c’est la même valeur, sinon -> erreur

	# 2 - On teste le type de la variable, si pas tableau -> Erreur

	lw t0, 12(a0)			# On récupère le type de la variable
	li t1, 2   			# Type attendu: entier
	bne t0, t1, error_var_is_not_array

    # 3 - On récupère la longueur du tableau avec get_array_length_from_addr

    call get_array_length_from_addr
    # Résultat en a0

    # 4 - Si l’index demandé est plus grand que la taille du tableau -> Erreur

	bge a1, a0, error_array_index_access

    # 5 - On met la valeur

	ld a0, 48(sp)
	ld a1, 40(sp)
	ld a2, 32(sp)

	li t1, 8
	mul t0, a1, t1
	addi t0, t0, 32
	add t0, t0, a0

	sd a2, 0(t0)

	# Restauration et retour
	ld ra, 56(sp)
	addi sp, sp, 64
	ret



str_to_int:

	addi sp, sp, -32            	# Create space on the stack
	sd ra, 24(sp)               	# Save return address

	li t0, 0                    	# buffer cursor
	li t1, 0                    	# current value
	li t2, 48                   	# '0' in ASCII
	add t3, a2, t2              	# '0' + base in ASCII

    loop_str_to_int:

        add t4, a0, t0              	# Getting the adress of the current buffer's character
        lb t5, 0(t4)                	# Getting the value of the current buffer's character

        blt t5, t2, fin_str_to_int  	# Stop at the first character that doesn't work
        bgt t5, t3, fin_str_to_int  	# Stop at the first character that doesn't work

        sub t5, t5, t2              	# Converting ASCII to digit
        mul t1, t1, a2              	# Multiplying the current decrypted value by the base
        add t1, t1, t5              	# Adding the new digit found

        addi t0, t0, 1              	# Incrementing the cursor
        bge t0, a1, fin_str_to_int  	# If it reach the end of the buffer, stop

        j loop_str_to_int

    fin_str_to_int:

        mv a3, t1                   	# Result in a3

        ld ra, 24(sp)               	# Restore return address
        addi sp, sp, 32             	# Deallocate stack space

        ret                         	# End of the function, returning to ra



get_var_addr_from_stack:

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -64
	sd ra, 56(sp)

    # 1 - Voir dans les variables globales l’adresse dans la pile de la variable demandée

    # l’adresse du tableau des premières occurences dans la pile
	la t0, first_stack_var_occurence

	li t2, 8
	mul t1, a0, t2		# On multiplie le numéro de la variable par 8 -> nb d’octets
	add t0, t0, t1		# En décalant du bon nombre d’octets, on obtient la case
	ld a0, 0(t0)		# On récupère la valeur dans la variable globale

	bne a0, zero, gvafs_lbl_trouve

    # 2 - Si l’adresse dans la variable globale vaut 0(NULL), on renvoie soit une erreur, soit qu’elle n’existe pas

	bne a1, zero, error_var_not_found

    li a1, 0
    j gvafs_lbl_fin

    # 3 - Sinon, on renvoie l’adresse trouvée

	gvafs_lbl_trouve:

	    li a1, 1

	gvafs_lbl_fin:

        # Restauration et retour
        ld ra, 56(sp)
        addi sp, sp, 64
        ret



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
    li t1, 9223372036854775807	# On récupère le vrai totem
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
        li t0, 9223372036854775807
        beq a1, t0, err_value_overflow

        # 4 - Finalement, fait une boucle sur le tableau et on sd la valeur à la bonne adresse

        ld a0, 48(sp)			# On restaure l’adresse de la variable

        # On va récupérer la taille du tableau avec get_arr_length_from_addr
        call get_arr_length_from_addr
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
    li t1, 9223372036854775807	# On récupère le vrai totem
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
	li a7, 9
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
        li a7, 9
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



get_value:

	# 1 - Récupérer l’adresse avec la fonction get_var_addr (option récursive activée)

	# Sauvegarde de l'adresse de retour et allocation de l'espace pile
	addi sp, sp, -32
	sd ra, 24(sp)

	# Récupérer l’adresse avec get_var_addr
	li a1, 1 			# Option erreur activée
	li a2, 1 			# Option récursive activée
	call get_var_addr
    # L’adresse est en a0

	sd a0, 16(sp)			# On sauvegarde l’adresse de la variable

	# 2 - Si pas du bon type, on récupère le type avec get_type_from_addr, on renvoie une erreur : ("Error: value is not integer !")

	# Vérification du type (doit être entier)
	call get_type_from_addr
    # Le type est en a0
	li t2, 1   			# Type attendu: entier
	bne a0, t2, error_value_not_integer

	# 3 - Sinon, on va renvoyer la valeur, avec get_var_value_from_addr

	# Charger la valeur à partir de l'adresse
    ld a0, 16(sp)			# On restaure l’adresse de la variable
	call get_var_value_from_addr
    # La valeur est en a0

	# Restauration et retour
	ld ra, 24(sp)
	addi sp, sp, 32
	ret



error:

    # 1 - Afficher le message d’erreur

    li a0, 1    				# file descriptor 1 (stdout)
    li a7, 64		# syscall number for write
    ecall       				# make the system call

    # 2 - Syscall pour exit avec une valeur de 1

    li a0, 1    				# error code = 1
    li a7, 93			# syscall number for exit
    ecall       				# make the system call

	ret



read_int:

	addi sp, sp, -32            	# Create space on the stack
	sd ra, 24(sp)               	# Save return address
	sd a2, 16(sp)               	# Save a2

	# Read user input
	la a1, tmp_buffer     	        # Address of input buffer
	li a2, 64             	        # Length of buffer
	li a7, 63           # Syscall for read
	li a0, 0              	        # File descriptor: stdin
	ecall

	# Convert user input into number
	la a0, tmp_buffer           	# Buffer address
	li a1, 64                   	# Length of buffer
	ld a2, 16(sp)               	# Load a2 from stack, Decimal base
	call str_to_int             	# Call the function to convert the str to int
	# The result is now in a3

	ld ra, 24(sp)               	# Restore return address
	addi sp, sp, 32             	# Deallocate stack space

	ret                         	# End of the function, returning to ra



reverse_buffer:

	addi sp, sp, -32            	# Create space on the stack
	sd ra, 24(sp)               	# Save return address

	li t0, 0                    	# buffer cursor
	mv t1, a1                   	# Get the length of the buffer into t1
	li t2, 2
	divu t1, t1, t2             	# Get the middle length of buffer

    loop_reverse_buffer:

        add t2, a0, a1              	# Get the adress of the end of the buffer
        addi t2, t2, -1             	#
        sub t2, t2, t0              	# Get the adress of the current buffer's character to inverse
        lb t3, 0(t2)                	# Get the value of the current buffer's character to inverse

        add t4, a0, t0              	# Get the adress of the current buffer's character
        lb t5, 0(t4)                	# Get the value of the current buffer's character

        sb t3, 0(t4)                	# Inverse the two values
        sb t5, 0(t2)                	# Inverse the two values

        addi t0, t0, 1              	# Next element
        bge t0, t1, fin_reverse_buffer  # Until reaching the end of the buffer

        j loop_reverse_buffer       	# Everything is right, so we can loop

    fin_reverse_buffer:

        ld ra, 24(sp)               	# Restore return address
        addi sp, sp, 32             	# Deallocate stack space

        ret                         	# End of the function, returns to ra


error_var_not_found:
error_var_totem:
error_var_is_not_int:
error_var_is_not_integer:
error_value_not_integer:
error_var_is_not_array:
error_array_dimensions:
err_value_overflow:
error_array_index_access:
error_variable_type:
err_div_by_0:

    la a1, print_error
    li a2, 61
    call error
