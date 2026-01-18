#include <stdio.h>
#include <stdlib.h>
#include <string.h>

void print_version() {
    printf("Membres du groupe:\n");
    printf("- CERISARA Nathan\n");
    printf("- GEROUILLE Guilhem\n");
    printf("- LARDY Emilie\n");
    printf("- TOUSSAINT Yann\n");
}

int compile_project(const char* input_name, const char *output_name, int withTOS) {
    // Compile the preprocesser file
    if (system("g++ -o preprocessing.exe preprocessing.cpp") != 0) {
        fprintf(stderr, "Error: Failed to compile preprocesser.\n");
        return 1;
    }
    // Execute preprocesser
    char command[256];
    snprintf(command, sizeof(command), "./preprocessing.exe %s ./input_processed.txt", input_name);
    if (system(command) != 0) {
        fprintf(stderr, "Error: Failed to execute preprocesser.\n");
        return 1;
    }
    // Compile the lexer file
    if (system("lex lexer.l") != 0) {
        fprintf(stderr, "Error: Failed to compile lexer.\n");
        return 1;
    }
    // Compile the grammar file
    if (system("yacc -d corec.y") != 0) {
        fprintf(stderr, "Error: Failed to compile grammar.\n");
        return 1;
    }
    // Link files into the final executable
    if (system("gcc lex.yy.c y.tab.c code_inter.c -o grammar.exe -lfl") != 0) {
        fprintf(stderr, "Error: Failed to link files.\n");
        return 1;
    }
    // Execute grammar
    char* grammar_command;
    if (withTOS)
    {
        grammar_command = "cat ./input_processed.txt | ./grammar.exe -tos > output_grammar.txt";
    }
    else
    {
        grammar_command = "cat ./input_processed.txt | ./grammar.exe > output_grammar.txt";
    }
    if (system(grammar_command) != 0) {
        fprintf(stderr, "Error: Failed to execute grammar.\n");
        return 1;
    }
    printf("Compilation successful. Output: %s\n", output_name);
    return 0;
}

void print_help() {
    printf("Usage: ./corec input_file [OPTIONS]\n");
    printf("Options:\n");
    printf("  -o <output>    Specify the output executable name.\n");
    printf("  -version       Display group members.\n");
    printf("  -tos           Print the symbol table in the grammar file.\n");
    printf("  --help         Show this help message.\n");
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Error: No arguments provided.\n");
        print_help();
        return 1;
    }

    const char *output_name = "output";  // Default output name
    const char *input_name = argv[1];
    int withTOS = 0;

    for (int i = 2; i < argc; ++i) {
        if (strcmp(argv[i], "-o") == 0) {
            if (i + 1 < argc) {
                output_name = argv[++i];
            } else {
                fprintf(stderr, "Error: Missing argument for -o.\n");
                return 1;
            }
        } else if (strcmp(argv[i], "-version") == 0) {
            print_version();
            return 0;
        } else if (strcmp(argv[i], "-tos") == 0) {
            withTOS = 1;
        } else if (strcmp(argv[i], "--help") == 0) {
            print_help();
            return 0;
        } else {
            fprintf(stderr, "Error: Unknown option %s.\n", argv[i]);
            print_help();
            return 1;
        }
    }

    return compile_project(input_name, output_name, withTOS);
}
