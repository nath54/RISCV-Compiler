%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "code_inter.h"
#include "variables_grammaire.h"
#include "y.tab.h"
//Nombre d'ids de variables/fonctions
int nb_ids_var = 0;
int nb_ids_fonc = 0;
int nb_temp_ids = 0; //pour compter les variables temporaires (pour leur donner un nom unique)
int nb_labels = 0;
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
//Tableau pour garder un historique des appels de fonction
//Utilise par precinst pour dupliquer les appels de fonction
int nb_appels = 0;
struct IdrefListe list_appels[MAX_NB_APPELS];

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
}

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

char* genereLabel()
{
  char* label = malloc(sizeof(char)*33);
  sprintf(label, "L%d", nb_labels);
  nb_labels++;
  return label;
}

%}


%union {
  char* str;
  char id[MAX_LENGTH_ID];
  int id_ref;
  int id_ref_list[MAX_FUNC_ARG+1];
  double reel;
  int nb;
  int dim[MAX_VAR_DIM+1];
  struct ListeChainee* liste;
  struct IdrefListe idrefliste;
  struct TokenArrayref arrayref;
  struct TokenDlist dlist;
  struct Boucle boucle;
  struct Arglist arglist;
  struct ArglistType arglisttype;
}

%token STRPROG STRDEF STRMAIN STRLOC STRIN STROUT STRINOUT STRDOM DOUBLEPOINT STRREC STRREAD STRPRINT STRPRINTSTR
%token <str> LESSOREQUAL GREATEROREQUAL DOUBLEEQUAL PLUSEQUAL MINUSEQUAL TIMESEQUAL DIVIDEEQUAL
%token <id> ID IDFONC
%token <str> CHAINE
%token <reel> FLOTTANT
%token <nb> ENTIER
%type <str> OP OPREL
%type <idrefliste> E ARRAY CALL ELTARG PRECINST
%type <arrayref> ARRAYREF
%type <dlist> DLIST
%type <arglist> ARGLIST
%type <arglisttype> ARG LARGS ARGS
%type <boucle> D DOMLIST DOM
%type <liste> B COND I LISTEI BLOCKINST REC DECL LDECL LOC FONC LFONC PROG LCALL
%right '='
%left '+' '-'
%left '*' '/' '%'
%left UMOINS
%nonassoc '(' ')'

%%

//Programme complet
PROG : STRPROG ID '{' LFONC STRDEF STRMAIN '{' LOC DOM REC '}' '}' { //Testé et validé
    $$ = $4;
    ajouteNoeud($$, "FUNCTION Main:");
    concatListes($$, $8);
    concatListes($$, $9.deb);
    concatListes($$, $10);
    concatListes($$, $9.fin);
    ajouteNoeud($$, "(exit;0)");

    afficheListe($$);
}
  ;

//Liste de fonctions
LFONC : LFONC FONC { $$ = $1; concatListes($$, $2); } //Testé et validé
  | { $$ = creeListe(); } //Testé et validé
  ;

//Fonction
FONC : STRDEF IDFONC '{' ARGS LOC DOM REC '}' { //Testé et validé
    if (find_id(func_ids, $2, &nb_ids_fonc) != -1)
    {
      yyerror("Id de fonction deja utilise");
      exit(1);
    }
    declare_id(func_ids, $2, &nb_ids_fonc);
    int idfonc = find_id(func_ids, $2, &nb_ids_fonc);
    $$ = creeListe();

    //Liste des arguments
    int nbin = $4.id_ref_in[0];
    int nbout = $4.id_ref_out[0];
    for (int i = 0; i <= nbin; i++)
    {
      func_args[idfonc][i] = $4.id_ref_in[i];
      if (i != 0) func_args_type[idfonc][i-1] = 1;
    }
    for (int i = 1; i <= nbout; i++)
    {
      int id_arg_out = $4.id_ref_out[i];
      int dejaIn = -1;
      for (int j = 1; j <= nbin; j++)
      {
        if (func_args[idfonc][j] == id_arg_out)
        {
          dejaIn = j;
        }
      }
      if (dejaIn != -1) //Deja un argument de type in
      {
        func_args_type[idfonc][dejaIn-1] = 3;
      }
      else //Argument out uniquement
      {
        int nbargs = func_args[idfonc][0];
        func_args[idfonc][nbargs+1] = id_arg_out;
        func_args_type[idfonc][nbargs] = 2;
        func_args[idfonc][0]++;
      }
    }

    //Creation label fonction
    char* labelFonc = "FONCTION ";
    addstrings(&labelFonc, 2, $2, ": (");
    for (int i = 1; i <= $4.id_ref_in[0]; i++)
    {
      if (i != 1) addstring(&labelFonc, ", ");
      addstring(&labelFonc, var_ids[$4.id_ref_in[i]]);
    }
    addstring(&labelFonc, ") -> (");
    for (int i = 1; i <= $4.id_ref_out[0]; i++)
    {
      if (i != 1) addstring(&labelFonc, ", ");
      addstring(&labelFonc, var_ids[$4.id_ref_out[i]]);
    }
    addstring(&labelFonc, ")");
    ajouteNoeud($$, labelFonc);

    //Ajout reste fonction
    concatListes($$, $4.liste);
    concatListes($$, $5);
    concatListes($$, $6.deb);
    concatListes($$, $7);
    concatListes($$, $6.fin);

    //Return
    char* out = "[";
    int premierOut = 1;
    for (int i = 1; i <= func_args[idfonc][0]; i++)
    {
      if (func_args_type[idfonc][i-1] >= 2) //out
      {
        if (premierOut)
        {
          premierOut = 0;
        }
        else
        {
          addstring(&out, ", ");
        }
        addstring(&out, var_ids[func_args[idfonc][i]]);
      }
    }
    addstring(&out, "]");
    char* ligne = createLine(2, "return", out);
    ajouteNoeud($$, ligne);
}
  ;

//Liste d'arguments d'une fonction
ARGS : '[' LARGS ']' { //Testé et validé
    $$.liste = $2.liste;
    //Copie de in
    for (int i = 0; i <= $2.id_ref_in[0]; i++)
    {
      $$.id_ref_in[i] = $2.id_ref_in[i];
    }
    //Copie de out
    for (int i = 0; i <= $2.id_ref_out[0]; i++)
    {
      $$.id_ref_out[i] = $2.id_ref_out[i];
    }
}
  | '[' ']' { //Testé et validé
    $$.liste = creeListe();
    $$.id_ref_in[0] = 0;
    $$.id_ref_out[0] = 0;
}
  ;

//Liste d'arguments dans la tableau des arguments
LARGS : LARGS ';' ARG { //Testé et validé
    //Copie de liste
    $$.liste = $1.liste;
    concatListes($$.liste, $3.liste);
    //Copie de in
    for (int i = 0; i <= $1.id_ref_in[0]; i++)
    {
      $$.id_ref_in[i] = $1.id_ref_in[i];
    }
    $$.id_ref_in[0] += $3.id_ref_in[0];
    for (int i = 1; i <= $3.id_ref_in[0]; i++)
    {
      $$.id_ref_in[i+$1.id_ref_in[0]] = $3.id_ref_in[i];
    }
    //Copie de out
    for (int i = 0; i <= $1.id_ref_out[0]; i++)
    {
      $$.id_ref_out[i] = $1.id_ref_out[i];
    }
    $$.id_ref_out[0] += $3.id_ref_out[0];
    for (int i = 1; i <= $3.id_ref_out[0]; i++)
    {
      $$.id_ref_out[i+$1.id_ref_out[0]] = $3.id_ref_out[i];
    }
}
  | ARG { //Testé et validé
    $$.liste = $1.liste;
    //Copie de in
    for (int i = 0; i <= $1.id_ref_in[0]; i++)
    {
      $$.id_ref_in[i] = $1.id_ref_in[i];
    }
    //Copie de out
    for (int i = 0; i <= $1.id_ref_out[0]; i++)
    {
      $$.id_ref_out[i] = $1.id_ref_out[i];
    }
}
  ;

//Un type d'arguments de la liste d'arguments
ARG : STRIN ':' ARGLIST { //Testé et validé
    $$.liste = $3.liste;
    int size_of_previous_list = $3.id_ref_list[0];  // Taille de la liste précédente (le premier élément représente la taille)
    for (int i = 0; i <= size_of_previous_list; i++) {
      $$.id_ref_in[i] = $3.id_ref_list[i];
    }
    $$.id_ref_out[0] = 0;
}
  | STROUT ':' ARGLIST { //Testé et validé
    $$.liste = $3.liste;
    int size_of_previous_list = $3.id_ref_list[0];  // Taille de la liste précédente (le premier élément représente la taille)
    for (int i = 0; i <= size_of_previous_list; i++) {
      $$.id_ref_out[i] = $3.id_ref_list[i];
    }
    $$.id_ref_in[0] = 0;
}
  | STRINOUT ':' ARGLIST { //Testé et validé
    $$.liste = $3.liste;
    int size_of_previous_list = $3.id_ref_list[0];  // Taille de la liste précédente (le premier élément représente la taille)
    for (int i = 0; i <= size_of_previous_list; i++) {
        $$.id_ref_in[i] = $3.id_ref_list[i];
        $$.id_ref_out[i] = $3.id_ref_list[i];
    }
}
  ;

//Liste d'argument d'un seul type (in, out ou inout)
ARGLIST : ARGLIST ',' ELTARG { //Testé et validé
    $$.liste = $1.liste;
    concatListes($$.liste, $3.liste);

    int size_of_previous_list = $1.id_ref_list[0];  // Taille de la liste précédente (le premier élément représente la taille)
    for (int i = 0; i <= size_of_previous_list; i++) {
      $$.id_ref_list[i] = $1.id_ref_list[i];
    }

    $$.id_ref_list[size_of_previous_list+1] = $3.id_ref; 
    $$.id_ref_list[0] = size_of_previous_list + 1;  // Mise à jour du compteur d'éléments
}
  | ELTARG { //Testé et validé
    $$.id_ref_list[0] = 1;
    $$.id_ref_list[1] = $1.id_ref;
    $$.liste = $1.liste;
  }
  ;

//Un argument d'une fonction
//ELTARG est un id_ref
//j'assume dès que id ou array est appelé la déclaration es automatique faite ?
//attend non c'est juste des id_refs
ELTARG : ARRAY { //Testé et validé
    int indice = find_id(var_ids, var_ids[$1.id_ref], &nb_ids_var);
    $$.id_ref = indice;
    $$.liste = $1.liste;
}
  | ID { //Testé et validé
    declare_id(var_ids, $1, &nb_ids_var);
    int indice = find_id(var_ids, $1, &nb_ids_var);
    $$.id_ref = indice;
    $$.liste = creeListe();
  }
  ;

//Partie loc d'une fonction
LOC : STRLOC ':' LDECL { $$ = $3; } //Testé et validé
  | STRLOC ':' { $$ = creeListe(); } //Testé et validé
  | { $$ = creeListe(); } //Testé et validé
  ;

//Liste de declarations
LDECL : LDECL ',' DECL { $$ = $1; concatListes($$, $3); } //Testé et validé
  | DECL { $$ = $1; } //Testé et validé
  ;

//Une declaration
//int declare_id(char list[MAX_NB_ID][MAX_LENGTH_ID], char *id, int *list_size)
DECL : ID { //Testé et validé
    /*
    if(find_id(var_ids, $1, &nb_ids_var)!=-1){
      yyerror("Variable déjà crée\n");
      exit(1);
    }
    */
    declare_id(var_ids, $1, &nb_ids_var);  //ajoute au tableau
    char *ligne = createLine(2, "init_stack_int", $1); // créer la ligne
    $$ = creeListe(); //créer la liste
    ajouteNoeud($$, ligne); //ajoute la ligne
}
  | ID '=' E { //Testé et validé
    /*if(find_id(var_ids, $1, &nb_ids_var)!=-1){
      yyerror("Variable déjà crée\n");
      exit(1);
    }*/
    declare_id(var_ids, $1, &nb_ids_var);
      
    $$ = $3.liste;

    char * ligne = createLine(2, "init_stack_int", $1);
    char * ligne2 = createLine(3, "set_var", $1, var_ids[$3.id_ref]);
    ajouteNoeud($$, ligne);
    ajouteNoeud($$, ligne2);
}
  | ARRAY { //Testé et validé
      $$ = $1.liste;  
  }
  ;

//Partie dom d'une fonction
DOM : STRDOM ':' DOMLIST { $$ = $3; } //Testé et validé
  | STRDOM ':' { $$.deb = creeListe(); $$.fin = creeListe(); } //Testé et validé
  | { $$.deb = creeListe(); $$.fin = creeListe(); } //Testé et validé
  ;

//Liste des domaines d'une fonction
DOMLIST : DOMLIST ',' D { //Testé et validé
    $$.deb = $1.deb;
    concatListes($$.deb, $3.deb);
    $$.fin = $3.fin;
    concatListes($$.fin, $1.fin);
}
  | D { $$ = $1; } //Testé et validé
  ;

//Un domaine d'une fonction (c'est un for)
D : ID STRIN '[' E DOUBLEPOINT E ']' { //Testé et validé
    //Init variables
    if (find_id(var_ids, $1, &nb_ids_var) == -1)
    {
      declare_id(var_ids, $1, &nb_ids_var);
    }
    $$.deb = $4.liste;
    concatListes($$.deb, $6.liste);
    $$.fin = creeListe();
    char* ligne = createLine(2, "init_stack_int", $1);
    ajouteNoeud($$.deb, ligne);
    ligne = createLine(3, "set_var", $1, var_ids[$4.id_ref]);
    ajouteNoeud($$.deb, ligne);
    
    //Corps for
    char *labelIf = genereLabel(), *labelBoucle = genereLabel(), *labelFin = genereLabel();
    ligne = strdup(labelIf);
    addstring(&ligne, ":");
    ajouteNoeud($$.deb, ligne);
    ligne = createLine(6, "if", "<=", $1, var_ids[$6.id_ref], labelBoucle, labelFin);
    ajouteNoeud($$.deb, ligne);
    ligne = strdup(labelBoucle);
    addstring(&ligne, ":");
    ajouteNoeud($$.deb, ligne);

    //Fin for
    ligne = createLine(2, "goto", labelIf);
    ajouteNoeud($$.fin, ligne);
    ligne = strdup(labelFin);
    addstring(&ligne, ":");
    ajouteNoeud($$.fin, ligne);
}
  ;

//Partie rec d'une fonction
REC : STRREC ':' BLOCKINST { $$ = $3; } //Testé et validé
  ;

//Bloc d'instructions (peut etre une unique instruction)
BLOCKINST : '{' LISTEI '}' { $$ = $2; } //Testé et validé
  | '{' '}' { $$ = creeListe(); } //Testé et validé
  | I { $$ = $1; } //Testé et validé
  ;

//Liste d'instruction (dans un bloc)
LISTEI : LISTEI ';' I { $$ = $1; concatListes($$, $3); } //Testé et validé
  | I { $$ = $1; } //Testé et validé
  ;

//Une instruction
I : COND { $$ = $1; } //Testé et validé
  | CALL {
    $$ = $1.liste;
}
  | ARRAYREF OP E { //Testé et validé
      $$ = $1.liste;
      concatListes($$, $3.liste);
      int idE = $3.id_ref;

      //Calcul de l'indice
      int nbDims = $1.dim[0];
      int indice = newtemp(), decalage = newtemp(), temp = newtemp();
      char* ligne = createLine(2, "init_stack_int", var_ids[indice]);
      ajouteNoeud($$, ligne);
      ligne = createLine(2, "init_stack_int", var_ids[decalage]);
      ajouteNoeud($$, ligne);
      ligne = createLine(2, "init_stack_int", var_ids[temp]);
      ajouteNoeud($$, ligne);
      ligne = createLine(3, "set_var", var_ids[indice], "0");
      ajouteNoeud($$, ligne);
      ligne = createLine(3, "set_var", var_ids[decalage], "1");
      ajouteNoeud($$, ligne);
      for (int i = nbDims; i >= 1; i--)
      {
        ligne = createLine(4, "*", var_ids[temp], var_ids[decalage], var_ids[$1.dim[i]]);
        ajouteNoeud($$, ligne);
        ligne = createLine(4, "+", var_ids[indice], var_ids[indice], var_ids[temp]);
        ajouteNoeud($$, ligne);
        ligne = createLine(4, "*", var_ids[decalage], var_ids[decalage], var_ids[var_dims[$1.id_ref][i]]);
        ajouteNoeud($$, ligne);
      }

      //Mise a jour
      if (strcmp($2, "=") != 0)
      {
        ligne = createLine(4, "get_arr_value", var_ids[temp], var_ids[$1.id_ref], var_ids[indice]);
        ajouteNoeud($$, ligne);
        char *op;
        if (strcmp($2, "+=") == 0)
        {
          op = "+";
        }
        else if (strcmp($2, "-=") == 0)
        {
          op = "-";
        }
        else if (strcmp($2, "*=") == 0)
        {
          op = "*";
        }
        else if (strcmp($2, "/=") == 0)
        {
          op = "/";
        }
        ligne = createLine(4, op, var_ids[temp], var_ids[temp], var_ids[$3.id_ref]);
        ajouteNoeud($$, ligne);
        ligne = createLine(4, "set_arr_value", var_ids[temp], var_ids[$1.id_ref], var_ids[indice]);
        ajouteNoeud($$, ligne);
      }
      else
      {
        ligne = createLine(4, "set_arr_value", var_ids[idE], var_ids[$1.id_ref], var_ids[indice]);
        ajouteNoeud($$, ligne);
      }
    }
  | ID OP E { //Testé et validé
      if (find_id(var_ids, $1, &nb_ids_var) == -1)
      {
        fprintf(stderr, "variable non déclarée : %s\n", $1);
        exit(1);
      }
      $$ = $3.liste;
      int idE = $3.id_ref;
      if (strcmp($2, "=") != 0)
      {
        char *op;
        if (strcmp($2, "+=") == 0)
        {
          op = "+";
        }
        else if (strcmp($2, "-=") == 0)
        {
          op = "-";
        }
        else if (strcmp($2, "*=") == 0)
        {
          op = "*";
        }
        else if (strcmp($2, "/=") == 0)
        {
          op = "/";
        }
        char* ligne = createLine(4, op, $1, $1, var_ids[$3.id_ref]);
        ajouteNoeud($$, ligne);
      }
      else
      {
        char* ligne = createLine(3, "set_var", $1, var_ids[idE]);
        ajouteNoeud($$, ligne);
      }
    }
  | STRREAD '(' ID ')' { //Testé et validé
      $$ = creeListe();
      char* ligne = createLine(2, "read", $3);
      ajouteNoeud($$, ligne);
    }
  | STRPRINT '(' E ')' { //Testé et validé
      $$ = $3.liste;
      char* ligne = createLine(2, "print", var_ids[$3.id_ref]);
      ajouteNoeud($$, ligne);
    }
  | STRPRINT '(' PRECINST ')' { //Testé et validé
      $$ = $3.liste;
      int count = 0;
      int id_ref;
      for (int i = 1; i <= func_args[$3.id_ref][0];i++){
        if (func_args_type[$3.id_ref][i-1] > 1){
          count++;
          id_ref = func_args[$3.id_ref][i];
        }
        if(count>1){
          yyerror("Appel à fonction avec plusieurs retour");
          exit(1);
        }
      }
      if (count==0)
      {
        yyerror("Appel à fonction avec aucun retour");
        exit(1);
      }
      char* ligne = createLine(2, "print", var_ids[id_ref]);
      ajouteNoeud($$, ligne);
    }
  | STRPRINTSTR '(' CHAINE ')' { //Testé et validé
      $$ = creeListe();
      char* ligne = createLine(2, "print_str", $3);
      ajouteNoeud($$, ligne);
    }
  ;

//Appel de fonction
//déclarer les tableaux avant le call
CALL : IDFONC '(' LCALL ')' { //Testé et validé
    int id_ref = find_id(func_ids, $1, &nb_ids_fonc);
    if(id_ref==-1){
      fprintf(stderr, "Appel à fonction non existante");
      exit(0);
    }
    else {
      $$.liste = $3;
      $$.id_ref = find_id(func_ids, $1, &nb_ids_fonc);

      //chercher si il existe des tableaux en arguments
      int nb_args = func_args[$$.id_ref][0];
      for(int i = 1; i<=nb_args; i++ ){
        int indice_arg = func_args[$$.id_ref][i];
        if(var_dims[indice_arg][0]!=0){
          char *array_name = var_ids[indice_arg];
          int taille = newtemp();

          char *ligne = createLine(2, "init_stack_int", var_ids[taille]);
          ajouteNoeud($$.liste, ligne);

          char* ligne2 = createLine(3, "set_value", var_ids[taille], "1");
          ajouteNoeud($$.liste, ligne2);
  
          // calcul de taille_value
          int nb_dim = var_dims[indice_arg][0];
          for (int i = 1; i <= nb_dim ; i++) {
            char* op = createLine(4, "*", var_ids[taille], var_ids[taille], var_ids[var_dims[indice_arg][i]]);
            ajouteNoeud($$.liste, op);
          }

          char *ligne3 = createLine(3, "init_heap_int_array", var_ids[indice_arg], var_ids[taille]);
          ajouteNoeud($$.liste, ligne3); 
        }
      }
      //déclarer l'appel à la fonction
      char* in = "[";
      char *out = "[";
      int a_in = 0;
      int a_out = 0;

      for(int i = 1; i <= nb_args; i++){
        if(func_args_type[$$.id_ref][i]%2==1){
          if (a_in) {
            addstring(&in, ", ");
          }
          else {
            a_in = 1;
          }
          addstring(&in, var_ids[func_args[$$.id_ref][i]]);
        }
      }

      for(int i = 1; i <= nb_args; i++){
        if(func_args_type[$$.id_ref][i]>=2){
          if (a_out) {
            addstring(&out, ", ");
          }
          else {
            a_out = 1;
          }
          addstring(&out, var_ids[func_args[$$.id_ref][i]]);
        }
      }

      addstring(&in, "]");
      addstring(&out, "]");

      char* ligne4 = createLine(4, "call", $1, in, out);
      ajouteNoeud($$.liste, ligne4);

      list_appels[nb_appels].liste = dupliqueListe($$.liste);
      list_appels[nb_appels].id_ref = $$.id_ref;
      nb_appels++;
    }
}
  | IDFONC '(' ')' { //Testé et validé
    int id_ref = find_id(func_ids, $1, &nb_ids_fonc);
    if(id_ref==-1){
      fprintf(stderr, "Appel à fonction non existante");
      exit(0);
    }
    else {
      $$.liste = creeListe();
      $$.id_ref = find_id(func_ids, $1, &nb_ids_fonc);

      //chercher si il existe des tableaux en arguments
      int nb_args = func_args[$$.id_ref][0];
      for(int i = 1; i<=nb_args; i++ ){
        int indice_arg = func_args[$$.id_ref][i];
        if(var_dims[indice_arg][0]!=0){
          char *array_name = var_ids[indice_arg];
          int taille = newtemp();

          char *ligne = createLine(2, "init_stack_int", var_ids[taille]);
          ajouteNoeud($$.liste, ligne);

          char* ligne2 = createLine(3, "set_value", var_ids[taille], "1");
          ajouteNoeud($$.liste, ligne2);
  
          // calcul de taille_value
          int nb_dim = var_dims[indice_arg][0];
          for (int i = 1; i <= nb_dim ; i++) {
            char* op = createLine(4, "*", var_ids[taille], var_ids[taille], var_ids[var_dims[indice_arg][i]]);
            ajouteNoeud($$.liste, op);
          }

          char *ligne3 = createLine(3, "init_heap_int_array", var_ids[indice_arg], var_ids[taille]);
          ajouteNoeud($$.liste, ligne3); 
        }
      }
      //déclarer l'appel à la fonction
      char* in = "[";
      char *out = "[";
      int a_in = 0;
      int a_out = 0;

      for(int i = 1; i <= nb_args; i++){
        if(func_args_type[$$.id_ref][i]%2==1){
          if (a_in) {
            addstring(&in, ", ");
          }
          else {
            a_in = 1;
          }
          addstring(&in, var_ids[func_args[$$.id_ref][i]]);
        }
      }

      for(int i = 1; i <= nb_args; i++){
        if(func_args_type[$$.id_ref][i]>=2){
          if (a_out) {
            addstring(&out, ", ");
          }
          else {
            a_out = 1;
          }
          addstring(&out, var_ids[func_args[$$.id_ref][i]]);
        }
      }

      addstring(&in, "]");
      addstring(&out, "]");

      char* ligne4 = createLine(4, "call", $1, in, out);
      ajouteNoeud($$.liste, ligne4);

      list_appels[nb_appels].liste = dupliqueListe($$.liste);
      list_appels[nb_appels].id_ref = $$.id_ref;
      nb_appels++;
    }
}
  | IDFONC { //Testé et validé
    int id_ref = find_id(func_ids, $1, &nb_ids_fonc);
    if(id_ref==-1){
      fprintf(stderr, "Appel à fonction non existante");
      exit(0);
    }
    else {
      $$.liste = creeListe();
      $$.id_ref = find_id(func_ids, $1, &nb_ids_fonc);

      //chercher si il existe des tableaux en arguments
      int nb_args = func_args[$$.id_ref][0];
      for(int i = 1; i<=nb_args; i++ ){
        int indice_arg = func_args[$$.id_ref][i];
        if(var_dims[indice_arg][0]!=0){
          char *array_name = var_ids[indice_arg];
          int taille = newtemp();

          char *ligne = createLine(2, "init_stack_int", var_ids[taille]);
          ajouteNoeud($$.liste, ligne);

          char* ligne2 = createLine(3, "set_value", var_ids[taille], "1");
          ajouteNoeud($$.liste, ligne2);
  
          // calcul de taille_value
          int nb_dim = var_dims[indice_arg][0];
          for (int i = 1; i <= nb_dim ; i++) {
            char* op = createLine(4, "*", var_ids[taille], var_ids[taille], var_ids[var_dims[indice_arg][i]]);
            ajouteNoeud($$.liste, op);
          }

          char *ligne3 = createLine(3, "init_heap_int_array", var_ids[indice_arg], var_ids[taille]);
          ajouteNoeud($$.liste, ligne3); 
        }
      }
      //déclarer l'appel à la fonction
      char* in = "[";
      char *out = "[";
      int a_in = 0;
      int a_out = 0;

      for(int i = 1; i <= nb_args; i++){
        if(func_args_type[$$.id_ref][i]%2==1){
          if (a_in) {
            addstring(&in, ", ");
          }
          else {
            a_in = 1;
          }
          addstring(&in, var_ids[func_args[$$.id_ref][i]]);
        }
      }

      for(int i = 1; i <= nb_args; i++){
        if(func_args_type[$$.id_ref][i]>=2){
          if (a_out) {
            addstring(&out, ", ");
          }
          else {
            a_out = 1;
          }
          addstring(&out, var_ids[func_args[$$.id_ref][i]]);
        }
      }

      addstring(&in, "]");
      addstring(&out, "]");

      char* ligne4 = createLine(4, "call", $1, in, out);
      ajouteNoeud($$.liste, ligne4);

      list_appels[nb_appels].liste = dupliqueListe($$.liste);
      list_appels[nb_appels].id_ref = $$.id_ref;
      nb_appels++;
    }
}
  ;

//Liste d'arguments dans un appel de fonction
LCALL : LCALL ',' CALL { //Testé et validé
    $$ = $1;
    concatListes($$, $3.liste);
}
  | LCALL ',' PRECINST { //Testé et validé
    $$ = $1;
    concatListes($$, $3.liste);
}
  | CALL { //Testé et validé
    $$ = $1.liste;
}
  | PRECINST { //Testé et validé
    $$ = $1.liste;
}
  ;

//Bloc conditionnel
COND : E OPREL E '?' B ':' B { //Testé et validé
    $$ = $1.liste;
    concatListes($$, $3.liste);
    char *labelTrue = genereLabel(), *labelFalse = genereLabel(), *labelFin = genereLabel();
    char *ligne;
    ligne = createLine(6, "if", $2, var_ids[$1.id_ref], var_ids[$3.id_ref], labelTrue, labelFalse);
    ajouteNoeud($$, ligne);

    //Partie true
    ligne = labelTrue;
    addstring(&ligne, ":");
    ajouteNoeud($$, ligne);
    concatListes($$, $5);
    ligne = createLine(2, "goto", labelFin);
    ajouteNoeud($$, ligne);

    //Partie false
    ligne = labelFalse;
    addstring(&ligne, ":");
    ajouteNoeud($$, ligne);
    concatListes($$, $7);
    ligne = createLine(2, "goto", labelFin);
    ajouteNoeud($$, ligne);

    //Partie fin
    ligne = labelFin;
    addstring(&ligne, ":");
    ajouteNoeud($$, ligne);
}
  ;

//Bloc d'instruction dans un bloc conditionnel
B : BLOCKINST { $$ = $1; } //Testé et validé
  | { $$ = creeListe(); } //Testé et validé
  ;

//Reference a un appel de fonction precedent
PRECINST : '%' ENTIER { //Testé et validé
    if ($2 > nb_appels)
    {
      yyerror("On remonte trop loin dans la file des appels");
      exit(1);
    }
    $$.liste = dupliqueListe(list_appels[nb_appels - $2].liste);
    $$.id_ref = list_appels[nb_appels - $2].id_ref;
}

//Tableau de flottants (declaration)
//gencode : (init_stack_int_array; var_name, arr_size)
//rappel: ARRAY est de type id_ref
//ID est de type char*
//DLIST de dtype dim
ARRAY : '(' ID ',' DLIST ')' { //Testé et validé
  /*if(find_id(var_ids, $2, &nb_ids_var) != -1){
    yyerror("nom de tableau déjà utilisé\n");
    exit(1);
  }*/
  $$.liste = $4.liste;
  declare_id(var_ids, $2, &nb_ids_var);
  int indice = find_id(var_ids, $2, &nb_ids_var);
  int taille = newtemp();
  char* ligne = createLine(2, "init_stack_int", var_ids[taille]);
  ajouteNoeud($$.liste, ligne);
  char* ligne2 = createLine(3, "set_value", var_ids[taille], "1");
  ajouteNoeud($$.liste, ligne2);

  // Stockage des dimensions du tableau
  for (int i = 0; i <= $4.dim[0]; i++) {
    var_dims[indice][i] = $4.dim[i]; // Copie les dimensions de $4 (DLIST)
    if (i != 0)
    {
      char *op = createLine(4, "*", var_ids[taille], var_ids[taille], var_ids[$4.dim[i]]);
      ajouteNoeud($$.liste, op);
    }
  }

  $$.id_ref = indice;
  char* ligne3 = createLine(3, "init_heap_int_array", $2, var_ids[taille]);
  ajouteNoeud($$.liste, ligne3);
}
  ;

//Reference a un element de tableau (pour l'assignation)
ARRAYREF : ID '[' DLIST ']' { //Testé et validé
  $$.liste = $3.liste;
  $$.id_ref = find_id(var_ids, $1, &nb_ids_var);
  if($$.id_ref==-1){
    fprintf(stderr, $1);
    fprintf(stderr, "Tableau n'existe pas\n");
    exit(1);
  }
  else{
    for (int i = 0; i <= $3.dim[0]; i++)
    {
      $$.dim[i] = $3.dim[i];
    }
  }
}
  ;

//Liste de dimensions/indices d'un tableau
DLIST : DLIST ',' E { //Testé et validé
    $$.liste = $1.liste;
    concatListes($$.liste, $3.liste);
    //Copie des dimensions
    for (int i = 0; i <= $1.dim[0]; i++)
    {
      $$.dim[i] = $1.dim[i];
    }
    //Ajout d'une dimension
    $$.dim[0]++;
    $$.dim[$$.dim[0]] = $3.id_ref;
}
  | E { //Testé et validé
    //Tableau a une dimension
    $$.liste = $1.liste;
    $$.dim[0] = 1;
    $$.dim[1] = $1.id_ref;
  }
  ;

//Expression arithmetique
E : E '+' E { //Testé et validé
    $$.liste = creeListe();
    concatListes($$.liste, $1.liste);
    concatListes($$.liste, $3.liste);
    int ref_temp = newtemp();
    char* ligne = createLine(2, "init_stack_int", var_ids[ref_temp]);
    ajouteNoeud($$.liste, ligne);

    char* ligne2 = createLine(4, "+", var_ids[ref_temp], var_ids[$1.id_ref], var_ids[$3.id_ref]);
    ajouteNoeud($$.liste, ligne2);
    $$.id_ref = ref_temp;
  }
  | E '-' E { //Testé et validé
    $$.liste = creeListe();
    concatListes($$.liste, $1.liste);
    concatListes($$.liste, $3.liste);
    int ref_temp = newtemp();
    char* ligne = createLine(2, "init_stack_int", var_ids[ref_temp]);
    ajouteNoeud($$.liste, ligne);

    char* ligne2 = createLine(4, "-", var_ids[ref_temp], var_ids[$1.id_ref], var_ids[$3.id_ref]);
    ajouteNoeud($$.liste, ligne2);
    $$.id_ref = ref_temp;
  }
  | '-' E %prec UMOINS { //Testé et validé
    $$.liste = creeListe();
    concatListes($$.liste, $2.liste);
    int ref_temp = newtemp();
    char* ligne = createLine(2, "init_stack_int", var_ids[ref_temp]);
    ajouteNoeud($$.liste, ligne);

    char* ligne2 = createLine(3, "-", var_ids[ref_temp], var_ids[$2.id_ref]);
    ajouteNoeud($$.liste, ligne2);
    $$.id_ref = ref_temp;
  }
  | E '*' E { //Testé et validé
    $$.liste = creeListe();
    concatListes($$.liste, $1.liste);
    concatListes($$.liste, $3.liste);
    int ref_temp = newtemp();
    char* ligne = createLine(2, "init_stack_int", var_ids[ref_temp]);
    ajouteNoeud($$.liste, ligne);

    char* ligne2 = createLine(4, "*", var_ids[ref_temp], var_ids[$1.id_ref], var_ids[$3.id_ref]);
    ajouteNoeud($$.liste, ligne2);
    $$.id_ref = ref_temp;
  }
  | E '/' E { //Testé et validé
    $$.liste = creeListe();
    concatListes($$.liste, $1.liste);
    concatListes($$.liste, $3.liste);
    int ref_temp = newtemp();
    char* ligne = createLine(2, "init_stack_int", var_ids[ref_temp]);
    ajouteNoeud($$.liste, ligne);

    char* ligne2 = createLine(4, "/", var_ids[ref_temp], var_ids[$1.id_ref], var_ids[$3.id_ref]);
    ajouteNoeud($$.liste, ligne2);
    $$.id_ref = ref_temp;
  }
  | E '%' E { //Testé et validé
    $$.liste = creeListe();
    concatListes($$.liste, $1.liste);
    concatListes($$.liste, $3.liste);
    int ref_temp = newtemp();
    char* ligne = createLine(2, "init_stack_int", var_ids[ref_temp]);
    ajouteNoeud($$.liste, ligne);

    char* ligne2 = createLine(4, "%", var_ids[ref_temp],var_ids[$1.id_ref], var_ids[$3.id_ref]);
    ajouteNoeud($$.liste, ligne2);
    $$.id_ref = ref_temp;
  }
  | '(' E ')' { //Testé et validé
    $$ = $2;
  }
  | ID { //Testé et validé
    int id = find_id(var_ids, $1, &nb_ids_var);
    if(id != -1){
      $$.id_ref = id;
      $$.liste = creeListe();
    }
    else{
      fprintf(stderr, "erreur: Variable non déclaré : %s\n", $1);
      return 0;
    }
  }
  | ARRAYREF { //Testé et validé
    $$.liste = $1.liste;
    $$.id_ref = newtemp();

    //Calcul de l'indice
    int nbDims = $1.dim[0];
    int indice = newtemp(), decalage = newtemp(), temp = newtemp();
    char* ligne = createLine(2, "init_stack_int", var_ids[indice]);
    ajouteNoeud($$.liste, ligne);
    ligne = createLine(2, "init_stack_int", var_ids[decalage]);
    ajouteNoeud($$.liste, ligne);
    ligne = createLine(2, "init_stack_int", var_ids[temp]);
    ajouteNoeud($$.liste, ligne);
    ligne = createLine(3, "set_var", var_ids[indice], "0");
    ajouteNoeud($$.liste, ligne);
    ligne = createLine(3, "set_var", var_ids[decalage], "1");
    ajouteNoeud($$.liste, ligne);
    for (int i = nbDims; i >= 1; i--)
    {
      ligne = createLine(4, "*", var_ids[temp], var_ids[decalage], var_ids[$1.dim[i]]);
      ajouteNoeud($$.liste, ligne);
      ligne = createLine(4, "+", var_ids[indice], var_ids[indice], var_ids[temp]);
      ajouteNoeud($$.liste, ligne);
      ligne = createLine(4, "*", var_ids[decalage], var_ids[decalage], var_ids[var_dims[$1.id_ref][i]]);
      ajouteNoeud($$.liste, ligne);
    }

    //Obtention de la valeur du tableau
    ligne = createLine(2, "init_stack_int", var_ids[$$.id_ref]);
    ajouteNoeud($$.liste, ligne);
    ligne = createLine(4, "get_arr_value", var_ids[$$.id_ref], var_ids[$1.id_ref], var_ids[indice]);
    ajouteNoeud($$.liste, ligne);
  }
  | ENTIER { //Testé et validé
    $$.liste = creeListe();
    int ref_temp = newtemp();
    $$.id_ref = ref_temp;

    char* ligne = createLine(2, "init_stack_int", var_ids[ref_temp]);
    ajouteNoeud($$.liste, ligne);
    char nb[12];
    sprintf(nb, "%d", $1);
    char* ligne2 = createLine(3, "set_value", var_ids[ref_temp], nb);
    ajouteNoeud($$.liste, ligne2);
  }
  | FLOTTANT {
    //////////////////ATTENTION PROBLEME INT/FLOTTANT
    /*
    $$.liste = creeListe();
    int ref_temp = newtemp();
    var_dims[ref_temp][0] = 1;
    var_dims[ref_temp][1] = 1;
    $$.id_ref = ref_temp;

    char* ligne = createLine(2, "init_stack_int", strdup($1));
    char* ligne2 = createLine(3, "set_value", var_ids[ref_temp], strdup($1));
    addstring(&ligne, ligne2);
    ajouteNoeud($$.liste, ligne);
    */
  }
  | CALL { //Testé et validé
    $$.liste = $1.liste;
    int count = 0;
    int id_ref;
    for (int i = 1; i <= func_args[$1.id_ref][0];i++){
      if (func_args_type[$1.id_ref][i-1] > 1){
        count++;
        id_ref = func_args[$1.id_ref][i];

      }
      if(count>1){
        yyerror("Appel à fonction avec plusieurs retour");
        exit(1);
      }
    }
    if (count==0)
    {
      yyerror("Appel à fonction avec aucun retour");
      exit(1);
    }
    $$.id_ref = id_ref;
  }

//Operateur d'affectation
OP : PLUSEQUAL {$$ = strdup("+=");} //Testé et validé
  | MINUSEQUAL {$$ = strdup("-=");} //Testé et validé
  | TIMESEQUAL {$$ = strdup("*=");} //Testé et validé
  | DIVIDEEQUAL {$$ = strdup("/=");} //Testé et validé
  | '=' {$$ = strdup("=");} //Testé et validé
  ;

//Operateur logique
OPREL : '<' {$$ = strdup("<");} //Testé et validé
  | '>' {$$ = strdup(">");} //Testé et validé
  | LESSOREQUAL {$$ = strdup("<=");} //Testé et validé
  | GREATEROREQUAL {$$ = strdup(">=");} //Testé et validé
  | DOUBLEEQUAL {$$ = strdup("==");} //Testé et validé}
  ;


%%

void main(int argc, char* argv[])
{
  initGlobal();

  yyparse();
}

int yyerror(char *s)
{
	fprintf(stderr, "Erreur : %s", s);
	return 0;
}
