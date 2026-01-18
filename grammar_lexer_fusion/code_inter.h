#ifndef CODE_INTER_H_INCLUDED
#define CODE_INTER_H_INCLUDED
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include "variables_grammaire.h"

//Ligne de code dans le code intermediaire
struct codeLine
{
    char *op, *x, *y, *res;
};

//Liste de lignes de code dans le code intermediaire
struct codeLines
{
    struct codeLine* tab;
    int size;
    int space;
};

//Code intermediaire complet
extern struct codeLines* globalCode;

extern void copystring(char** dest, char* source);
extern void addstring(char** dest, char* source);
void addstrings(char **dest, int count, ...);
extern char* createLine(int n, ...);
extern struct codeLine* initCodeLine(char* op, char* x, char* y, char* res);
extern void copyCodeLine(struct codeLine* dest, struct codeLine* source);
extern struct codeLines* initCodeLines();
extern void pushCodeLines(struct codeLines* tab, struct codeLine* line);
extern void afficheCodeLine(struct codeLine* line);
extern void afficheCodeLines(struct codeLines* tab);

//Liste de references a des lignes du code intermediaire
struct codeList
{
    int *list;
    int size;
};

//true, false, next et follow vus en TD (follow peut etre inutile)
struct blocCodeList
{
    struct codeList ltrue, lfalse, lnext, lfollow;
};

extern struct codeList* crelist(int adresse);
extern void supList(struct codeList* list);
extern struct codeList* concat(struct codeList* listA, struct codeList* listB);
extern void complete(struct codeList* list, int adresse);
extern void gencode(char* op, char* x, char* y, char* res);
extern void afficheCodeList(struct codeList* list);
extern void initGlobal();


/////////////////////////
// LISTE CHAINEE
/////////////////////////

//Noeud d'une liste chainee
struct Noeud
{
    char* data; //Ligne de code
    struct Noeud* suiv; //Noeud suivant
};

struct ListeChainee
{
    struct Noeud* deb; //Premier noeud de la chaine
    struct Noeud* fin; //Dernier noeud de la chaine
};

struct ListeChainee* creeListe();
struct ListeChainee* dupliqueListe(struct ListeChainee* liste);
//Ajoute la ligne de code 'ligne' a la liste chainee 'liste'
void ajouteNoeud(struct ListeChainee* liste, const char* ligne);
//Concatene les listes chainees listeA et listeB
//Le resultat est stocke dans listeA
void concatListes(struct ListeChainee* listeA, struct ListeChainee* listeB);
//Affiche dans la sortie standard la liste chainee element par element
void afficheListe(struct ListeChainee* liste);


////////////////////////////////////////
// STRUCTURES POUR LES TOKENS
////////////////////////////////////////

struct IdrefListe
{
    int id_ref;
    struct ListeChainee* liste;
};

struct TokenArrayref
{
    int dim[MAX_VAR_DIM+1]; //Indice du tableau
    int id_ref; //Variable tableau
    struct ListeChainee* liste;
};

struct TokenDlist
{
    int dim[MAX_VAR_DIM+1];
    struct ListeChainee* liste;
};

struct Boucle
{
    struct ListeChainee* deb; //Debut du code intermediaire
    //On laisse vide au milieu pour pouvoir completer l'interieur
    struct ListeChainee* fin; //Fin du code intermediaire
};

struct Arglist
{
    int id_ref_list[MAX_FUNC_ARG+1];
    struct ListeChainee* liste;
};

struct ArglistType
{
    int id_ref_in[MAX_FUNC_ARG+1];
    int id_ref_out[MAX_FUNC_ARG+1];
    struct ListeChainee* liste;
};

#endif