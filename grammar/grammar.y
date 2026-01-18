%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "y.tab.h"
#define MAX_NB_ID 1000
#define MAX_LENGTH_ID 100
#define MAX_VAR_DIM 100
#define MAX_FUNC_ARG 100
//Nombre d'ids de variables/fonctions
int nb_ids_var = 0;
int nb_ids_fonc = 0;
int nb_temp_ids = 0; //pour compter les variables temporaires (pour leur donner un nom unique)
//Tableaux des ids de variables
char var_ids[MAX_NB_ID][MAX_LENGTH_ID];
//Dimensions des variables/tableaux
//Format : [nb_dim, dim_1, dim_2, ...]
//Entier : nb_dim = 0
int var_dims[MAX_NB_ID][MAX_VAR_DIM+1];
//Tableau de booleens (1 = variable locale, 0 = non definie localement)
int local_vars[MAX_NB_ID];
//Tableaux des ids de fonctions
char func_ids[MAX_NB_ID][MAX_LENGTH_ID];
//Liste des arguments de fonctions
//Format : [nb_args, id_ref_arg_1, id_ref_arg_2, ...]
int func_args[MAX_NB_ID][MAX_FUNC_ARG+1];
//Type des arguments de fonctions (1 pour in, 2 pour out, 3 pour inout)
//Attention ce tableau ne contient pas le nombre d'arguments, voir func_args pour la taille du tableau
int func_args_type[MAX_NB_ID][MAX_FUNC_ARG];

//Fonction yacc/lex
int yylex();
int yyerror(char*);

//returns indice of the id (-1 if not found)
int find_id(char list[MAX_NB_ID][MAX_LENGTH_ID], char *id, int *list_size)
{
	for (int i = 0; i < *list_size; i++)
	{
		if (strcmp(list[i], id) == 0)
		{
			return i;
		}
	}
	return -1;
}

//returns 1 if declaration was done successfully, 0 otherwise
int declare_id(char list[MAX_NB_ID][MAX_LENGTH_ID], char *id, int *list_size)
{
	if (*list_size == MAX_NB_ID || find_id(list, id, list_size) != -1)
	{
		return 0;
	}
	strcpy(list[*list_size], id);
	(*list_size)++;
  return 1;
}

void gencode(const char* op, const char* arg1, const char* arg2, const char* result);
void initGlobal();

//creates a new id of the form tXX with XX being the lowest integer available
int newtemp()
{
	char *id = malloc(sizeof(char)*33);
	sprintf(id, "t%d", nb_temp_ids);
	while (find_id(var_ids, id, &nb_ids_var) != -1)
	{
		nb_temp_ids++;
		sprintf(id, "t%d", nb_temp_ids);
	}
	declare_id(var_ids, id, &nb_ids_var);
	nb_temp_ids++;
	gencode("declare", "", "", id);
	return find_id(var_ids, id, &nb_ids_var);
}
%}


%union {
  char* str;
  char id[MAX_LENGTH_ID];
  int id_ref;
  int id_ref_list[MAX_FUNC_ARG];
  double reel;
  int nb;
  int dim[MAX_VAR_DIM+1];
  struct blocCodeList bloc;
}

%token STRPROG STRDEF STRMAIN STRLOC STRIN STROUT STRINOUT STRDOM DOUBLEPOINT STRREC STRREAD STRPRINT STRPRINTSTR
%token <str> LESSOREQUAL GREATEROREQUAL DOUBLEEQUAL PLUSEQUAL MINUSEQUAL TIMESEQUAL DIVIDEEQUAL
%token <id> ID IDFONC
%token <str> CHAINE
%token <reel> FLOTTANT
%token <nb> ENTIER
%type <str> OP OPREL
%type <id_ref> E ARRAY ARRAYREF PRECINST CALL ELTARG
%type <list_id_ref> LCALL ARGLIST ARG
%type <dim> DLIST
%type <bloc> B COND I LISTEI BLOCKINST REC D DOMLIST DOM DECL LDECL LOC FONC LFONC LARGS ARGS PROG
%right '='
%left '+' '-'
%left '*' '/' '%'
%left UMOINS
%nonassoc '(' ')'

%%

//Programme complet
PROG : STRPROG ID '{' LFONC STRDEF STRMAIN '{' LOC DOM REC '}' '}' {}
  ;

//Liste de fonctions
LFONC : LFONC FONC {}
  | {}
  ;

//Fonction
FONC : STRDEF ID '{' ARGS LOC DOM REC '}' {}
  ;

//Liste d'arguments d'une fonction
ARGS : '[' LARGS ']' {}
  | '[' ']' {}
  ;

//Liste d'arguments dans la tableau des arguments
LARGS : LARGS ';' ARG {}
  | ARG {}
  ;

//Un type d'arguments de la liste d'arguments
ARG : STRIN ARGLIST {}
  | STROUT ARGLIST {}
  | STRINOUT ARGLIST {}
  ;

//Liste d'argument d'un seul type (in, out ou inout)
ARGLIST : ARGLIST ',' ELTARG {}
  | ELTARG {}
  ;

//Un argument d'une fonction
ELTARG : ARRAY {}
  | ID {}
  ;

//Partie loc d'une fonction
LOC : STRLOC LDECL {}
  | STRLOC {}
  | {}
  ;

//Liste de declarations
LDECL : LDECL ',' DECL {}
  | DECL {}
  ;

//Une declaration
DECL : ID {}
  | ID '=' E {}
  | ARRAY {}
  ;

//Partie dom d'une fonction
DOM : STRDOM DOMLIST {}
  | {}
  ;

//Liste des domaines d'une fonction
DOMLIST : DOMLIST ',' D {}
  | {}
  ;

//Un domaine d'une fonction (c'est un for)
D : ID STRIN '[' E DOUBLEPOINT E ']' {}
  ;

//Partie rec d'une fonction
REC : STRREC BLOCKINST {}
  ;

//Bloc d'instructions (peut etre une unique instruction)
BLOCKINST : '{' LISTEI '}' {}
  | I {}
  ;

//Liste d'instruction (dans un bloc)
LISTEI : LISTEI ';' I {}
  | I {}
  ;

//Une instruction
I : COND {}
  | CALL {}
  | ARRAYREF OP E {}
  | ID OP E {}
  | STRREAD '(' ID ')' {}
  | STRPRINT '(' ID ')' {}
  | STRPRINT '(' CALL ')' {}
  | STRPRINT '(' ARRAYREF ')' {}
  | STRPRINT '(' PRECINST ')' {}
  | STRPRINTSTR '(' CHAINE ')' {}
  ;

//Appel de fonction
CALL : IDFONC '(' LCALL ')' {}
  | IDFONC {}
  ;

//Liste d'arguments dans un appel de fonction
LCALL : LCALL ',' CALL {}
  | LCALL ',' PRECINST {}
  | {}
  ;

//Bloc conditionnel
COND : E OPREL E '?' B ':' B {}
  ;

//Bloc d'instruction dans un bloc conditionnel
B : BLOCKINST {}
  | {}
  ;

//Reference a un appel de fonction precedent
PRECINST : '%' ENTIER {}

//Tableau de flottants (declaration)
ARRAY : '(' ID ',' DLIST ')' {}
  ;

//Reference a un element de tableau
ARRAYREF : ID '[' DLIST ']' {}
  ;

//Liste de dimensions/indices d'un tableau
DLIST : DLIST ',' E {}
  | E {}
  ;

//Expression arithmetique
E : E '+' E {}
  | E '-' E {}
  | '-' E %prec UMOINS {}
  | E '*' E {}
  | E '/' E {}
  | E '%' E {}
  | '(' E ')' {}
  | ID {}
  | ARRAYREF {}
  | ENTIER {}
  | FLOTTANT {}
  | CALL {}

//Operateur d'affectation
OP : PLUSEQUAL {}
  | MINUSEQUAL {}
  | TIMESEQUAL {}
  | DIVIDEEQUAL {}
  | '=' {}
  ;

//Operateur logique
OPREL : '<' {}
  | '>' {}
  | LESSOREQUAL {}
  | GREATEROREQUAL {}
  | DOUBLEEQUAL {}
  ;

%%

int main(int argc, char* argv[])
{
  initGlobal();
  yyparse();
  return 0;
}

int yyerror(char *s)
{
	fprintf(stderr, "Erreur : %s", s);
	return 0;
}
