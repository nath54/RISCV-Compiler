#include "code_inter.h"

//Code intermediaire complet
struct codeLines* globalCode;

void copystring(char** dest, char* source)
{
    *dest = malloc(sizeof(char) * (strlen(source) + 1));
    strcpy(*dest, source);
}

void addstring(char** dest, char* source)
{
    char* destcopy = strdup(*dest);
    *dest = malloc(sizeof(char) * (strlen(*dest) + strlen(source) + 1));
    strcpy(*dest, destcopy);
    strcpy((*dest) + strlen(*dest), source);
    free(destcopy);
}

void addstrings(char **dest, int count, ...)
{
  va_list args;
  va_start(args, count);
  
  for (int i = 0; i < count; i++)
  {
    char* source = va_arg(args, char*);
    addstring(dest, source);
  }
  va_end(args);
}

char* createLine(int n, ...){
    va_list args;
    va_start(args, n);

    char* res = malloc(2); // Pour "(" et le '\0'
    if (!res) {
        perror("Erreur d'allocation mémoire");
        exit(EXIT_FAILURE);
    }
    strcpy(res, "(");

    for (int i = 1; i <= n; i++) {
        if (i != 1) addstring(&res, ";");
        char* nextArg = va_arg(args, char*);
        addstring(&res, nextArg);
    }

    addstring(&res, ")");
    //penser à mettre un retour à la ligne si l'affichage est niqué

    va_end(args);
    return res;
}

struct codeLine* initCodeLine(char* op, char* x, char* y, char* res)
{
    struct codeLine* line = malloc(sizeof(struct codeLine));
    copystring(&line->op, op);
    copystring(&line->x, x);
    copystring(&line->y, y);
    copystring(&line->res, res);
    return line;
}

void copyCodeLine(struct codeLine* dest, struct codeLine* source)
{
    copystring(&dest->op, source->op);
    copystring(&dest->x, source->x);
    copystring(&dest->y, source->y);
    copystring(&dest->res, source->res);
}

struct codeLines* initCodeLines()
{
    struct codeLines* tab = malloc(sizeof(struct codeLines));
    tab->tab = malloc(sizeof(struct codeLine)*1);
    tab->size = 0;
    tab->space = 1;
    return tab;
}

void pushCodeLines(struct codeLines* tab, struct codeLine* line)
{
    if (tab->size == tab->space)
    {
        tab->space *= 2;
        struct codeLine* temp = malloc(sizeof(struct codeLine) * tab->space);
        for (int i = 0; i < tab->size; i++)
        {
            copyCodeLine(&temp[i], &tab->tab[i]);
        }
        free(tab->tab);
        tab->tab = temp;
    }
    copyCodeLine(&tab->tab[tab->size], line);
    tab->size++;
}

void afficheCodeLine(struct codeLine* line)
{
    printf("(%s,%s,%s,%s)\n", line->op, line->x, line->y, line->res);
}

void afficheCodeLines(struct codeLines* tab)
{
    for (int i = 0; i < tab->size; i++)
    {
        afficheCodeLine(&tab->tab[i]);
    }
}

struct codeList* crelist(int adresse)
{
    struct codeList* list = malloc(sizeof(struct codeList));
    list->list = malloc(sizeof(int)*1);
    list->size = 1;
    list->list[0] = adresse;
    return list;
}

void supList(struct codeList* list)
{
    free(list->list);
    free(list);
}

struct codeList* concat(struct codeList* listA, struct codeList* listB)
{
    struct codeList* listC = malloc(sizeof(struct codeList));
    listC->size = listA->size + listB->size;
    listC->list = malloc(sizeof(int) * (listC->size));
    for (int i = 0; i < listA->size; i++)
    {
        listC->list[i] = listA->list[i];
    }
    for (int i = 0; i < listB->size; i++)
    {
        listC->list[i + listA->size] = listB->list[i];
    }
    return listC;
}

void complete(struct codeList* list, int adresse)
{
    for (int i = 0; i < list->size; i++)
    {
        int lineId = list->list[i];
        char* buffer = malloc(sizeof(char) * 33);
        sprintf(buffer, "%d", adresse);
        free(globalCode->tab[lineId].res);
        copystring(&globalCode->tab[lineId].res, buffer);
        free(buffer);
    }
}

void gencode(char* op, char* x, char* y, char* res)
{
    struct codeLine* line = initCodeLine(op, x, y, res);
    //afficheCodeLine(line);
    pushCodeLines(globalCode, line);
    free(line);
}

void afficheCodeList(struct codeList* list)
{
    for (int i = 0; i < list->size; i++)
    {
        printf("%d ", list->list[i]);
    }
    printf("\n");
}

void initGlobal()
{
    globalCode = initCodeLines();
}













///////////////////////////////
// LISTE CHAINEE
///////////////////////////////



struct ListeChainee* creeListe()
{
    struct ListeChainee* liste = malloc(sizeof(struct ListeChainee));
    liste->deb = NULL;
    liste->fin = NULL;
    return liste;
}

struct ListeChainee* dupliqueListe(struct ListeChainee* liste)
{
    struct ListeChainee* Nliste = creeListe();
    struct Noeud* noeud = liste->deb;
    while (noeud)
    {
        ajouteNoeud(Nliste, noeud->data);
        noeud = noeud->suiv;
    }
    return Nliste;
}

//Ajoute la ligne de code 'ligne' a la liste chainee 'liste'
void ajouteNoeud(struct ListeChainee* liste, const char* ligne)
{
    struct Noeud* noeud = malloc(sizeof(struct Noeud));
    noeud->data = strdup(ligne);
    noeud->suiv = NULL;
    if (!liste->deb)
    {
        liste->deb = noeud;
        liste->fin = noeud;
        return;
    }
    liste->fin->suiv = noeud;
    liste->fin = noeud;
}

//Concatene les listes chainees listeA et listeB
//Le resultat est stocke dans listeA
void concatListes(struct ListeChainee* listeA, struct ListeChainee* listeB)
{
    if (!listeA->deb)
    {
        listeA->deb = listeB->deb;
        listeA->fin = listeB->fin;
        return;
    }
    if (!listeB->deb) return;
    listeA->fin->suiv = listeB->deb;
    listeA->fin = listeB->fin;
}

//Affiche dans la sortie standard la liste chainee element par element
void afficheListe(struct ListeChainee* liste)
{
    struct Noeud* noeud = liste->deb;
    while (noeud)
    {
        printf("%s\n", noeud->data);
        noeud = noeud->suiv;
    }
}