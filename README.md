# RISCV-Compiler: Compilateur COREC vers RISC-V 64-bit

Ce projet implémente un compilateur pour le langage **COREC** (COmputed RECurrences), un DSL conçu pour simplifier la programmation de calculs sur des tableaux multidimensionnels (notamment pour des relations de récurrence). Le code est compilé vers de l'assembleur **RISC-V 64-bit**.

## 👥 Auteurs (Groupe COMPIGNYE)

- **Nathan CERISARA** (SDIA+SDSC) : Backend (Code Intermédiaire -> RISC-V), interpréteur, optimisation.
- **Yann TOUSSAINT** (I3D) : Lexer et tokenisation.
- **Guilhem GEROUILLE** (SDSC) : Grammaire et génération de code intermédiaire.
- **Emilie LARDY** (SDSC) : Grammaire et génération de code intermédiaire.

## 📁 Structure du Projet

Le projet est divisé en deux parties principales :

1.  **Frontend (`grammar_lexer_fusion/`)** :
    - Analyse le code COREC.
    - Génère un **Code Intermédiaire** (format spécifique documenté dans le rapport).
    - Basé sur `lex` (Flex) et `yacc` (Bison).
    - Point d'entrée : `corec.c`.

2.  **Backend (`riscv/`)** :
    - Convertit le Code Intermédiaire en assembleur RISC-V 64-bit.
    - Écrit en Python.
    - Génère deux versions de l'assembleur :
        - `code_riscv_rars.s` : Compatible avec le simulateur **RARS**.
        - `code_riscv_linux_kernel.s` : Compatible avec un environnement **Linux RISC-V** natif.

## 🛠️ Prérequis

Pour compiler et utiliser le projet, vous avez besoin de :

- **GCC** et **G++**
- **Flex** (Lex)
- **Bison** (Yacc)
- **Python 3**
- Un simulateur RISC-V comme **RARS** (pour exécuter le code généré sans matériel dédié).

## 🚀 Installation et Compilation

1.  **Compiler le frontend** :

    Rendez-vous dans le dossier `grammar_lexer_fusion` et compilez l'exécutable `corec` :

    ```bash
    cd grammar_lexer_fusion
    make
    # Ou manuellement : gcc -o corec corec.c
    cd ..
    ```

    Cela générera l'exécutable `grammar_lexer_fusion/corec`.

## 📖 Utilisation

La compilation d'un fichier COREC se fait en deux étapes : génération du code intermédiaire, puis conversion en RISC-V.

### 1. Génération du Code Intermédiaire

Utilisez l'exécutable `corec` pour compiler votre source COREC (ex: `input.corec`) :

```bash
./grammar_lexer_fusion/corec <input.corec>
```

> **Note** : Cette commande génère un fichier `output_grammar.txt` contenant le code intermédiaire, ainsi qu'un fichier `input_processed.txt` (étape de pré-traitement).

### 2. Génération de l'Assembleur RISC-V

Utilisez le script Python pour convertir le code intermédiaire en assembleur :

```bash
python3 riscv/convert_intermediate_to_riscv.py output_grammar.txt
```

### 3. Résultat

Le script génère deux fichiers dans le répertoire courant :

- `code_riscv_rars.s` : À utiliser avec le simulateur RARS.
- `code_riscv_linux_kernel.s` : À utiliser sur une machine Linux RISC-V.

## 🧪 Tests

Un dossier `tests/` contient des exemples de scripts pour valider le compilateur.

## 📄 Documentation

Pour plus de détails sur la syntaxe du langage COREC, la structure du code intermédiaire ou les choix d'implémentation RISC-V, veuillez consulter le rapport : [Rapport_Projet_Compilation_24_25.pdf](Rapport_Projet_Compilation_24_25.pdf).
