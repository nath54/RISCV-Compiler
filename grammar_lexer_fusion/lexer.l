%{

#include <stdio.h>
#include <ctype.h>  // Inclusion de la bibliothèque ctype pour la gestion des caractères
#include <stdlib.h>
#include <string.h>
#include "code_inter.h"
#include "variables_grammaire.h"
#include "y.tab.h"


%}

%%
\/\/.*             { /* ignore les commentaires ligne simple */ }
\/\*([^*\n]|\*+[^*/]|\n)*\*\/       { /* ignore les commentaires multilignes */}
"prog"             { return STRPROG; }
"def"              { return STRDEF; }
"$Main"            { return STRMAIN; }
"Loc"             { return STRLOC; }
"in"               { return STRIN; }
"out"              { return STROUT; }
"inout"            { return STRINOUT; }
"Dom"             { return STRDOM; }
"Rec"             { return STRREC; }
"read"             { return STRREAD; }
"print"            { return STRPRINT; }
"printstr"         { return STRPRINTSTR; }
"<="               { yylval.str = strdup(yytext); return LESSOREQUAL; }
">="               { yylval.str = strdup(yytext); return GREATEROREQUAL; }
"=="               { yylval.str = strdup(yytext); return DOUBLEEQUAL; }
"+="               { yylval.str = strdup(yytext); return PLUSEQUAL; }
"-="               { yylval.str = strdup(yytext); return MINUSEQUAL; }
"*="               { yylval.str = strdup(yytext); return TIMESEQUAL; }
"/="               { yylval.str = strdup(yytext); return DIVIDEEQUAL; }
"%"                { return '%'; }
"="                { return '='; }
"+"                { return '+'; }
"-"                { return '-'; }
"*"                { return '*'; }
"/"                { return '/'; }
"("                { return '('; }
")"                { return ')'; }
"{"                { return '{'; }
"}"                { return '}'; }
"["                { return '['; }
"]"                { return ']'; }
","                { return ','; }
";"                { return ';'; }
".."               { return DOUBLEPOINT; }
":"                { return ':'; }
"?"                { return '?'; }
"<"                { return '<'; }
">"                { return '>'; }
[0-9]+             { yylval.nb = atoi(yytext); return ENTIER; }
[0-9]+"."[0-9]+    { yylval.reel = atof(yytext); return FLOTTANT; }
\"[^\"]*\"         { yylval.str = strdup(yytext); return CHAINE; }
\$[a-zA-Z_][a-zA-Z0-9_]* { strncpy(yylval.id, &yytext[1], strlen(yytext)); return IDFONC; }
[a-zA-Z_][a-zA-Z0-9_]* { strcpy(yylval.id, yytext); return ID; }
[ \t\n\r]+         { /* Ignore whitespaces */ }
.                  { printf("Unknown character: %s\n", yytext); }
%%

int yywrap() { return 1; }
