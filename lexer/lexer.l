%{
#include "y.tab.h"
#include <stdio.h>
#include <ctype.h>  // Inclusion de la bibliothèque ctype pour la gestion des caractères
#include <stdlib.h>
#include <string.h>
%}

%%
"prog"             { return STRPROG; }
"def"              { return STRDEF; }
"main"             { return STRMAIN; }
"loc"              { return STRLOC; }
"in"               { return STRIN; }
"out"              { return STROUT; }
"inout"            { return STRINOUT; }
"dom"              { return STRDOM; }
"rec"              { return STRREC; }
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
":"                { return DOUBLEPOINT; }
"?"                { return '?'; }
"%"[0-9]+          { yylval.nb = atoi(&yytext[1]); return ENTIER; }
[0-9]+             { yylval.nb = atoi(yytext); return ENTIER; }
[0-9]+"."[0-9]+    { yylval.reel = atof(yytext); return FLOTTANT; }
\"[^\"]*\"         { yylval.str = strdup(yytext); return CHAINE; }
[a-zA-Z_][a-zA-Z0-9_]* {
                     yylval.str = strdup(yytext); 
                     return strcmp(yytext, "def") == 0 ? IDFONC : ID; 
                   }
[ \t\n\r]+         { /* Ignore whitespaces */ }
.                  { printf("Unknown character: %s\n", yytext); }
%%

int yywrap() { return 1; }
