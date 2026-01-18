#
import sys
import os
import random

#
ID_CHARS: str = "azertyuiopqsdfghjklmwxcvbnAZERTYUIOPQSDFGHJKLMWXCVBN_0123456789"
DIGITS: str = "1234567890"

VARIABLES_TOTEM: int = 2**63 - 1

# 0 = linux kernel, 1 = rars
SYSCALL_NUMBERS: dict[str, tuple[int, int]] = {
    "read": (63, 63),
    "write": (64, 64),
    "exit": (93, 93),
    "break": (214, 9)
}

#
DEBUG_CODE: bool = False
INTERPRETE: bool = False

#
instructions: list[str] = []

#
prompts_str: list[str] = []

#
functions_loaded_instructions: dict[str, list[tuple | str]] = {}

#
functions_labels: dict[str, dict[str, int]] = {}

#
functions_blocks: dict[str, dict[int, tuple[int, int, list[int], bool]]] = {}

#
functions_blocks_per_instructions: dict[str, list[int]] = {}

#
functions: dict[str, list[str]] = {}

#
functions_arguments: dict[str, tuple[list[str], list[str]]] = {}

#
tests_runs_functions_explored: dict[str, list[int]] = {}
#
nb_tests_runs: int = 0
nb_instructions_per_test_runs: list[int] = []
#
EXPLORED_CODE_PERCENTAGE_GOAL: list[float] = [100.0, 75.0, 65.0, 55.0, 45.0, 35.0]
MAX_NB_TESTS_RUNS: int = len(EXPLORED_CODE_PERCENTAGE_GOAL)
#
MAX_INSTRUCTIONS_PER_TESTS: int = 9000000

#
functions_riscv_code_rars: dict[str, str] = {}
functions_riscv_code_linux_kernel: dict[str, str] = {}
final_code_labels: set[str] = set()

#
var_codes: dict[str, int] = {}
var_code_id: int = 1

#
print_global_vars: dict[str, str] = {}
print_gv_idx: int = 1

#
custom_labels_code: set[str] = set()
custom_labels_code_gen_idx: int = 1

#
def get_var_code(var_name: str) -> int:
    global var_code_id
    #
    if var_name not in var_codes:
        var_codes[var_name] = var_code_id
        var_code_id += 1
    #
    return var_codes[var_name]

#
def get_print_global_var(print_msg: str) -> str:
    global print_gv_idx
    #
    if print_msg not in print_global_vars:
        print_global_vars[print_msg] = f"print_gv_{print_gv_idx}"
        print_gv_idx += 1
    #
    return print_global_vars[print_msg]

#
def generate_label() -> str:
    global custom_labels_code_gen_idx
    #
    generated_label: str = f"CUSTOM_LABEL_{custom_labels_code_gen_idx}"
    custom_labels_code_gen_idx += 1
    #
    return generated_label

#
def get_percentage_of_explored_code() -> float:
    #
    tot_nb_of_instructions: float = 0.0
    explored_instructions: float = 0.0
    #
    fn_name: str
    for fn_name in functions_loaded_instructions:
        tot_nb_of_instructions += len(functions_loaded_instructions[fn_name])
    #
    for fn_name in tests_runs_functions_explored:
        for v in tests_runs_functions_explored[fn_name]:
            if v > 0:
                explored_instructions += 1
    #
    if tot_nb_of_instructions == 0:
        return 0
    else:
        return explored_instructions / tot_nb_of_instructions * 100.0

#
def get_stack_idx(stack: list[tuple[str, int]], var_name: str) -> int:
    #
    res: int = 0
    #
    for i in range(len(stack))[::-1]:
        #
        if var_name == stack[i][0]:
            return res
        #
        res += stack[i][1]
    #
    raise UserWarning(f"Error : {var_name} not in stack {stack}")

#
def load_instruction(instruction: str) -> tuple:
    #
    res: list = []

    #
    instruction = instruction.strip()

    #
    if not instruction.startswith("("):
        raise UserWarning(f"Syntax error : \n{instruction}")

    #
    i: int = instruction.find(")")

    #
    if i < 0:
        raise UserWarning(f"Syntax error : \n{instruction}")

    #
    instruction = instruction[1: i]

    #
    res = [a.strip() for a in instruction.split(";")]

    #
    for i in range(len(res)):
        #
        r: str = res[i]
        #
        if r.startswith("["):
            if not r.endswith("]"):
                raise UserWarning(f"Syntax error : a [ is opened and not closed !\nin instruction : `{instruction}`\nat : `{r}`")
            #
            res[i] = [a for a in [a.strip() for a in r[1:-1].split(",")] if len(a) > 0]

        #
        if len(r) > 0 and all([c in DIGITS for c in r]):
            res[i] = int(r)

        #
        if r.startswith("\"") and r.endswith("\""):
            res[i] = r[1:-1]

    #
    return tuple(res)

#
def traite_0_load_arguments(function_name: str) -> None:
    #
    args_in: list[str] = []
    args_out: list[str] = []

    #
    if function_name != "Main":  # FUNCTION function_name: (arg_in, ...) -> (arg_out, ...)

        # Get the arguments
        function_line = functions[function_name][0]

        #
        i0: int = function_line.find("(")
        i1: int = function_line.find(")", i0)
        #
        if i1 < 0:
            raise UserWarning(f"Syntax error  in function {function_name}: \n{function_line}")
        #
        i2: int = function_line.find("(", i1)
        #
        if i2 < 0:
            raise UserWarning(f"Syntax error  in function {function_name}: \n{function_line}")
        #
        i3: int = function_line.find(")", i2)
        #
        if i3 < 0:
            raise UserWarning(f"Syntax error  in function {function_name}: \n{function_line}")
        #
        first_args_lst: str = function_line[i0+1: i1]
        second_args_lst: str = function_line[i2+1: i3]

        #
        args_in = [a for a in [a.strip() for a in first_args_lst.split(",")] if a]
        args_out = [a for a in [a.strip() for a in second_args_lst.split(",")] if a]

    #
    functions_arguments[function_name] = (args_in, args_out)

#
def traite_1_load_instructions(function_name: str, to_verify: list[tuple], labels: dict[str, int]):

    #
    loaded_instructions: list[tuple | str] = []

    #
    idx_instruction: int = 1
    nb_instructions: int = len(functions[function_name])
    #
    for idx_instruction in range(1, nb_instructions):
        #
        instruction: str = functions[function_name][idx_instruction]

        #
        if "(" not in instruction or ")" not in instruction and ":" in instruction:
            # LABEL
            i0 = instruction.find(":")
            label: str = instruction[:i0].strip()
            #
            for c in label:
                if c not in ID_CHARS:
                    raise UserWarning(f"Error : LABEL is mispelled, cannot have char `{c}` or `{label}` in a label name !")
            #
            labels[label] = -1
            #
            loaded_instructions.append( label )
        #
        elif "(" in instruction and ")" in instruction:
            #
            instruction_tuple: tuple = load_instruction(instruction)
            #
            if instruction_tuple[0] == "goto":
                #
                to_verify.append(("label_exists", instruction_tuple[1]))
            #
            elif instruction_tuple[0] == "if":
                #
                to_verify.append(("label_exists", instruction_tuple[4]))
                #
                if len(instruction_tuple) == 6:
                    to_verify.append(("label_exists", instruction_tuple[5]))
            #
            loaded_instructions.append( instruction_tuple )
    #
    functions_loaded_instructions[function_name] = loaded_instructions

#
def traite_2_detect_blocks(loaded_instructions: list[tuple | str], labels: dict[str, int], blocks: dict[int, tuple[int, int, list[int], bool]], blocks_per_instruction: list[int]) -> None:
    # Detect blocks of code
    new_block: bool = False
    cur_block: int = -1
    beg_of_cur_block: int = -1
    following_block_is_new_block: bool = False
    i: int = 0
    for i in range(0, len(loaded_instructions)):
        #
        cur_instr: str | tuple = loaded_instructions[i]
        #
        if i == 0:
            new_block = True
        #
        if following_block_is_new_block:
            new_block = True
            following_block_is_new_block = False
        #
        if isinstance(cur_instr, str): # label
            new_block = True
            labels[cur_instr] = cur_block + 1
        #
        elif cur_instr[0] in ["if", "goto"]:
            following_block_is_new_block = True
        #
        if new_block:
            new_block = False
            if cur_block >= 0:
                blocks[cur_block] = (beg_of_cur_block, i-1, [], False)
            cur_block += 1
            beg_of_cur_block = i

        #
        blocks_per_instruction.append(cur_block)

    # print(f"\n\n\nDEBUG : blocks = {blocks}\n\ncur_block = {cur_block} \n | i = {i}\n | beg_of_cur_block = {beg_of_cur_block}\n\n\n")

    # print(f"\n\n\nDEBUG | instructions = {loaded_instructions} | len(loaded_instructions) = {len(loaded_instructions)}\n\n\n")

    # create last block
    if cur_block >= 0 and (i) - beg_of_cur_block > 0:
        blocks[cur_block] = (beg_of_cur_block, i-1, [], False)

    # End of this function

#
def traite_2_5_blocks_per_instruction(loaded_instructions: list[tuple | str], labels: dict[str, int], blocks: dict[int, tuple[int, int, list[int], bool]], blocks_per_instruction: list[int]):

    #
    for i in range(len(loaded_instructions)):
        #
        cur_instr = loaded_instructions[i]
        #
        #
        if isinstance(cur_instr, str): # label
            #
            continue
        #
        can_go_to_next_block: bool = True
        #
        if cur_instr[0] == "goto":
            blocks[blocks_per_instruction[i]][2].append( labels[cur_instr[1]] )
            can_go_to_next_block = False
        #
        if cur_instr[0] == "if":
            blocks[blocks_per_instruction[i]][2].append( labels[cur_instr[4]] )
            #
            if len(cur_instr) == 6:
                blocks[blocks_per_instruction[i]][2].append( labels[cur_instr[5]] )
                can_go_to_next_block = False
        #
        if cur_instr[0] == "return" or cur_instr[0] == "exit":
            tmp: list = list(blocks[blocks_per_instruction[i]])
            tmp[3] = True
            blocks[blocks_per_instruction[i]] = tuple(tmp)
        #
        if i + 1 < len(loaded_instructions):
            if blocks_per_instruction[i+1] != blocks_per_instruction[i] and can_go_to_next_block:
                blocks[blocks_per_instruction[i]][2].append( blocks_per_instruction[i+1] )

#
def get_variable_value_from_test_run(simulation_dict_data: dict, var_name: str) -> int | list[int]:

    #
    var_type: int
    where: int
    var_idx: int
    var_type, where, var_idx = find_if_variable_exists(simulation_dict_data=simulation_dict_data, var_name=var_name)
    #
    if var_name.startswith("."):
        return simulation_dict_data["stack"][var_idx][3]
    #
    elif var_type == -1:
        raise UserWarning(f"Erreur : Variable {var_name} non trouvée !")
    #
    elif where == 0:  # stack
        #
        if var_type <= 1:
            return simulation_dict_data["stack"][var_idx][3]
        #
        elif var_type == 2 or var_type == 4: # Address to variable / array in stack
            true_var_idx: int = simulation_dict_data["stack"][var_idx][3]
            return simulation_dict_data["stack"][true_var_idx][3]
        #
        elif var_type == 5: # Address to array in heap
            true_var_idx = simulation_dict_data["stack"][var_idx][3]
            return simulation_dict_data["heap"][true_var_idx][3]
        #
        elif var_type == 3 or var_type == 6: # Address to variable / array in global
            return simulation_dict_data["global_variables"][var_name]
    #
    elif where == 1:  # heap
        #
        if var_type <= 1:
            return simulation_dict_data["stack"][var_idx][3]

        # Shouldn't be address nor global variables here

    elif where == 2:    # Global variables
        #
        if var_type <= 1:
            return simulation_dict_data["global_variables"][var_name]

        # Shouldn't be address nor global variables here

    #
    raise UserWarning(f"Erreur : variable `{var_name}` non trouvée !")

#
def get_variable_heap_idx_from_test_run(simulation_dict_data: dict, var_name: str, error_if_not_found: bool = True) -> int:

    # Try to get from heap
    i: int = len(simulation_dict_data["heap"]) - 1
    #
    while i >= 0:
        if simulation_dict_data["heap"][i][0] == var_name:
            return i
        #
        i -= 1

    #
    if error_if_not_found:
        raise UserWarning(f"Erreur : variable `{var_name}` non trouvée dans le heap !")
    #
    return -1

#
def get_variable_stack_idx_from_test_run(simulation_dict_data: dict, var_name: str, error_if_not_found: bool = True) -> int:

    # Try to get from heap
    i: int = len(simulation_dict_data["stack"]) - 1
    #
    while i >= 0:
        if simulation_dict_data["stack"][i][0] == var_name:# tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
            return i
        #
        i -= 1

    #
    if error_if_not_found:
        raise UserWarning(f"Erreur : variable `{var_name}` non trouvée dans la stack !")
    #
    return -1

#
def create_tuple_from_variable_name(simulation_dict_data: dict, var_name: str) -> tuple:

    # tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]

    # On va chercher dans la stack
    # Try to get from stack
    i: int = len(simulation_dict_data["stack"]) - 1
    #
    while i >= 0:
        if simulation_dict_data["stack"][i][0] == var_name: # tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
            #
            if simulation_dict_data["stack"][i][2] == 0: # variable
                return (var_name, 4, 2, i)
            #
            elif simulation_dict_data["stack"][i][2] == 1: # tableau
                return (var_name, 4, 4, i)
            #
            else:  # Déjà une adresse, on peut renvoyer la même
                #
                return simulation_dict_data["stack"][i]
        #
        i -= 1


    # On va chercher dans le heap
    # Try to get from heap
    i = len(simulation_dict_data["heap"]) - 1
    #
    while i >= 0:
        if simulation_dict_data["heap"][i][0] == var_name:
            #
            if simulation_dict_data["heap"][i][2] == 1: # tableau
                return (var_name, 4, 5, i)
            #
            else:  # Déjà une adresse, on peut renvoyer la même
                return simulation_dict_data["heap"][i]
        #
        i -= 1


    # On va chercher dans le global
    if var_name in simulation_dict_data["global_variables"]:
        #
        if simulation_dict_data["global_variables"][var_name][1] == 0: # variable
            #
            return (var_name, 4, 3, -1)
        #
        elif simulation_dict_data["global_variables"][var_name][1] == 1: # variable
            #
            return (var_name, 4, 5, -1)
        #
        else:  # Déjà une adresse, on peut renvoyer la même
            t: tuple = simulation_dict_data["global_variables"][var_name]
            return (var_name, t[0], t[1], t[2])

    #
    raise UserWarning(f"Erreur : La variable `{var_name}` n'a été trouvée nulle part")

#
def find_if_variable_exists(simulation_dict_data: dict, var_name: str) -> tuple[int, int, int]:
    # Returns:
    # tuple[0] = var_type
    #   * -1 = if variable doesn't exists, else, returns the type of the variable :
    #   *  0 = variable,
    #   *  1 = tableau,
    #   *  2 = adresse vers variable dans la stack,
    #   *  3 = adresse vers variable dans global,
    #   *  4 = adresse vers tableau dans la stack,
    #   *  5 = adresse vers tableau dans le heap,
    #   *  6 = adresse vers tableau dans les variables globales
    # tuple[1] = where
    #   * 0 = stack
    #   * 1 = heap
    #   * 2 = variables globales
    # tuple[2] = idx if in stack or heap
    #

    # On va chercher dans la stack
    # Try to get from stack
    i: int = len(simulation_dict_data["stack"]) - 1
    #
    while i >= 0:
        if simulation_dict_data["stack"][i][0] == var_name: # tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
            #
            if simulation_dict_data["stack"][i][2] == 0: # variable
                return (0, 0, i)
            #
            elif simulation_dict_data["stack"][i][2] == 1: # tableau
                return (1, 0, i)
            #
            else:  # Déjà une adresse, on peut renvoyer la même
                return (simulation_dict_data["stack"][i][2], 0, i)
        #
        i -= 1

    # On va chercher dans le heap
    # Try to get from heap
    i = len(simulation_dict_data["heap"]) - 1
    #
    while i >= 0:
        if simulation_dict_data["heap"][i][0] == var_name:
            #
            if simulation_dict_data["heap"][i][2] == 1: # tableau
                return (1, 1, i)
            #
            else:  # Déjà une adresse, on peut renvoyer la même
                return (simulation_dict_data["heap"][i][2], 1, i)
        #
        i -= 1


    # On va chercher dans le global
    if var_name in simulation_dict_data["global_variables"]:
        #
        if simulation_dict_data["global_variables"][var_name][1] == 0: # variable
            #
            return (0, 2, -1)
        #
        elif simulation_dict_data["global_variables"][var_name][1] == 1: # variable
            #
            return (1, 2, -1)
        #
        else:  # Déjà une adresse, on peut renvoyer la même
            return (simulation_dict_data["global_variables"][var_name][1], 2, -1)

    #
    return (-1, -1, -1)

#
def get_arr_idx(simulation_dict_data: dict, var_name: str, arr_sizes: int | list[int], arr_idx: int | list[int], tot_arr_size: int) -> int:
    #
    if isinstance(arr_idx, int):
        #
        if arr_idx > tot_arr_size:
            raise UserWarning(f"Erreur : Tentative d'accès à un index du tableau `{var_name}` qui dépasse la taille totale du tableau ({arr_idx} > {tot_arr_size})")
        #
        return arr_idx
    #
    elif isinstance(arr_idx, list):
        #
        if isinstance(arr_sizes, int):
            raise UserWarning(f"Erreur de Code intermédiaire, dans une manipulation du tableau `{var_name}` : liste d'index de tableau alors que entier pour taille de tableau.")
        #
        if len(arr_idx) != len(arr_sizes):
            raise UserWarning(f"Erreur de Code intermédiaire, dans une manipulation du tableau `{var_name}` : tailles différentes de liste d'index de tableau et de liste de tailles de tableau")
        #
        idx: int = 0
        #
        for i in range(len(arr_sizes)):
            #
            factor: int = 1
            for j in range(i, len(arr_sizes) - 1):
                factor *= arr_sizes[j]
            #
            idx += factor * arr_idx[i]
        #
        return idx
    #
    elif isinstance(arr_idx, str):
        #
        idx = get_value(simulation_dict_data=simulation_dict_data, var_name=arr_idx)
        #
        if idx > tot_arr_size:
            #
            raise UserWarning(f"Erreur : Tentative d'accès à un index du tableau `{var_name}` qui dépasse la taille totale du tableau ({idx} > {tot_arr_size})")
        #
        return idx
    #
    return 0

#
def get_arr(simulation_dict_data: dict, var_name: str) -> list[int]:
    #
    var_type: int
    where: int
    var_idx: int
    var_type, where, var_idx = find_if_variable_exists(simulation_dict_data=simulation_dict_data, var_name=var_name)
    #
    if var_type == -1:
        raise UserWarning(f"Erreur : le tableau {var_name} n'existe pas")
    elif var_type == 0:
        raise UserWarning(f"Erreur : la variable {var_name} est un entier, pas un tableau !")
    elif var_type == 2:
        raise UserWarning(f"Erreur : la variable {var_name} est une adresse vers un entier, pas un tableau !")
    elif var_type == 3:
        raise UserWarning(f"Erreur : la variable {var_name} est une adresse vers un entier, pas un tableau !")
    #
    arr: list[int] = []
    #
    if var_type == 1:
        #
        if where == 0: # stack
            #
            arr = simulation_dict_data["stack"][var_idx][3]
            #
        elif where == 1: # heap
            #
            arr = simulation_dict_data["heap"][var_idx][3]
            #
        elif where == 2: # global variables
            #
            arr = simulation_dict_data["global_variables"][var_name]
            #
    #
    elif var_type == 4: # address to arr in stack
        #
        if where == 0: # stack
            #
            true_var_idx: int = simulation_dict_data["stack"][var_idx][3]
            arr = simulation_dict_data["stack"][true_var_idx][3]
            #
        elif where == 1: # heap
            #
            true_var_idx = simulation_dict_data["heap"][var_idx][3]
            arr = simulation_dict_data["heap"][true_var_idx][3]
            #
        elif where == 2: # global variables
            #
            arr = simulation_dict_data["global_variables"][var_name]
            #
        #
    elif var_type == 5: # address to arr in heap
        #
        if where == 0: # stack
            #
            true_var_idx = simulation_dict_data["stack"][var_idx][3]
            #
            arr = simulation_dict_data["heap"][true_var_idx][3]
            #
        elif where == 1: # heap
            #
            true_var_idx = simulation_dict_data["heap"][var_idx][3]
            arr = simulation_dict_data["heap"][true_var_idx][3]
            #
        elif where == 2: # global variables
            #
            arr = simulation_dict_data["global_variables"][var_name]
            #
        #
    elif var_type == 6: # address to arr in global variables
        #
        arr = simulation_dict_data["global_variables"][var_name]
        #
    #
    return arr

#
def get_arr_value(simulation_dict_data: dict, var_name: str, arr_sizes: int | list[int], arr_idx: int | list[int]) -> int:
    #
    arr: list[int] = get_arr(simulation_dict_data=simulation_dict_data, var_name=var_name)
    #
    tot_arr_size: int = len(arr)
    #
    if arr_sizes != -1:
        if isinstance(arr_sizes, int):
            tot_arr_size = arr_sizes
        elif isinstance(arr_sizes, list):
            tot_arr_size = 1
            for ars in arr_sizes:
                tot_arr_size *= ars
        elif isinstance(arr_sizes, str):
            tot_arr_size = get_value(simulation_dict_data=simulation_dict_data, var_name=arr_sizes)
        #
        if tot_arr_size > len(arr):
            raise UserWarning(f"Erreur : Spécificaion de taille totale du tableau `{var_name}` qui dépasse la réelle taille totale du tableau ({tot_arr_size} > {len(arr)})")
    #
    idx: int = get_arr_idx(simulation_dict_data=simulation_dict_data, var_name=var_name, arr_sizes=arr_sizes, arr_idx=arr_idx, tot_arr_size=tot_arr_size)
    #
    return arr[idx]

#
def set_arr_value(simulation_dict_data: dict, var_name: str, arr_sizes: int | list[int], arr_idx: int | list[int], value: int) -> None:
    #
    arr: list[int] = get_arr(simulation_dict_data=simulation_dict_data, var_name=var_name)
    #
    tot_arr_size: int = len(arr)
    #
    if arr_sizes != -1:
        if isinstance(arr_sizes, int):
            tot_arr_size = arr_sizes
        elif isinstance(arr_sizes, list):
            tot_arr_size = 1
            for ars in arr_sizes:
                tot_arr_size *= ars
        elif isinstance(arr_sizes, str):
            tot_arr_size = get_value(simulation_dict_data=simulation_dict_data, var_name=arr_sizes)
        #
        if tot_arr_size > len(arr):
            raise UserWarning(f"Erreur : Spécificaion de taille totale du tableau `{var_name}` qui dépasse la réelle taille totale du tableau ({tot_arr_size} > {len(arr)})")
    #
    idx: int = get_arr_idx(simulation_dict_data=simulation_dict_data, var_name=var_name, arr_sizes=arr_sizes, arr_idx=arr_idx, tot_arr_size=tot_arr_size)
    #
    arr[idx] = value

#
def get_value(simulation_dict_data: dict, var_name: str) -> int:
    #
    var_type: int
    where: int
    var_idx: int
    var_type, where, var_idx = find_if_variable_exists(simulation_dict_data=simulation_dict_data, var_name=var_name)
    #
    if var_type != 0 and var_type != 2 and var_type != 3:
        raise UserWarning(f"Erreur : La variable {var_name} n'est pas un entier !")
    #
    if var_type == 0:
        #
        if where == 0: # stack
            #
            return simulation_dict_data["stack"][var_idx][3]
            #
        elif where == 1: # heap
            #
            return simulation_dict_data["heap"][var_idx][3]
            #
        elif where == 2: # global variables
            #
            return simulation_dict_data["global_variables"][var_name]
            #
    #
    elif var_type == 2: # address to value in stack
        #
        if where == 0: # stack
            #
            true_var_idx: int = simulation_dict_data["stack"][var_idx][3]
            return simulation_dict_data["stack"][true_var_idx][3]
            #
        elif where == 2: # global variables
            #
            return simulation_dict_data["global_variables"][var_name]
            #
        #
    elif var_type == 3: # address to var in global variables
        #
        return simulation_dict_data["global_variables"][var_name]
    #
    return 0

#
def set_value(simulation_dict_data: dict, var_name: str, value: int) -> None:
    #
    var_type: int
    where: int
    var_idx: int
    var_type, where, var_idx = find_if_variable_exists(simulation_dict_data=simulation_dict_data, var_name=var_name)
    #
    if var_type == -1: # New variable, create it in the stack
        # tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
        simulation_dict_data["stack"].append( (var_name, 4, 0, value) )
        simulation_dict_data["sp"] += 4
        #
        return
    #
    if var_type != 0 and var_type != 2 and var_type != 3:
        raise UserWarning(f"Erreur : La variable {var_name} n'est pas un entier !")
    #
    if var_type == 0:
        #
        if where == 0: # stack
            #
            t: list = list(simulation_dict_data["stack"][var_idx])
            t[3] = value
            #
            simulation_dict_data["stack"][var_idx] = tuple(t)
            #
        elif where == 2: # global variables
            #
            simulation_dict_data["global_variables"][var_name] = value
            #
    #
    elif var_type == 2: # address to value in stack
        #
        if where == 0: # stack
            #
            true_var_idx: int = simulation_dict_data["stack"][var_idx][3]
            t = list(simulation_dict_data["stack"][true_var_idx])
            t[3] = value
            #
            simulation_dict_data["stack"][true_var_idx] = tuple(t)
            #
        elif where == 2: # global variables
            #
            simulation_dict_data["global_variables"][var_name] = value
            #
        #
    elif var_type == 3: # address to var in global variables
        #
        simulation_dict_data["global_variables"][var_name] = value

#
def aux_rec_traite_3_tests_runs(simulation_dict_data: dict) -> dict:
    #
    cur_fn: str = simulation_dict_data["current_function"]
    cur_instr: int = simulation_dict_data["current_function_instruction"]
    #
    nb_instructions: int = len(functions_loaded_instructions[cur_fn])
    #
    if DEBUG_CODE:
        current_stack: list[tuple[str, int, int, int]] = simulation_dict_data["stack"]
        current_heap: list[tuple[str, int, int, int]] = simulation_dict_data["heap"]
        print(f"\nTEST RUN | function = {cur_fn}")
        print(f"TEST RUN | current_stack = {current_stack}")
        print(f"TEST RUN | current_heap = {current_heap}")

    #
    if cur_fn not in tests_runs_functions_explored:
        tests_runs_functions_explored[cur_fn] = [0] * nb_instructions

    #
    while cur_instr < nb_instructions:
        #
        simulation_dict_data["current_function_instruction"] = cur_instr
        #
        instr: str | tuple = functions_loaded_instructions[cur_fn][cur_instr]
        #
        if DEBUG_CODE:
            current_stack = simulation_dict_data["stack"]
            current_heap = simulation_dict_data["heap"]
            print(f"\nTEST RUN | current_function_instruction ({cur_instr}) = {instr}")
            print(f"TEST RUN | current_stack = {current_stack}")
            print(f"TEST RUN | current_heap = {current_heap}")
        #
        tests_runs_functions_explored[cur_fn][cur_instr] += 1
        nb_instructions_per_test_runs[nb_tests_runs] += 1
        #
        if nb_instructions_per_test_runs[nb_tests_runs] >= MAX_INSTRUCTIONS_PER_TESTS:
            simulation_dict_data["ended"] = True
            return simulation_dict_data
        #
        if isinstance(instr, str):
            if DEBUG_CODE:
                print(f"TEST RUN | just a label {instr})")
            cur_instr += 1
            continue
        #
        elif instr[0] == "call": # Appel de fonction
            #
            if instr[1] not in functions_arguments:
                raise UserWarning(f"Erreur : appel à une fonction qui n'existe pas : `{instr[1]}`")
            #
            nb_in: int = len(instr[2])
            nb_out: int = len(instr[3])
            #
            fn_args_in: list[str] = functions_arguments[instr[1]][0]
            fn_args_out: list[str] = functions_arguments[instr[1]][1]
            #
            if nb_in != len(fn_args_in):
                raise UserWarning(f"Erreur : pas le bon nombre d'arguments !\narguments demandés en entrée pour la fonctions {instr[1]} : {fn_args_in}\narguments reçus : {instr[2]}")
            #
            if nb_out != len(fn_args_out):
                raise UserWarning(f"Erreur : pas le bon nombre d'arguments !\nsorties demandés pour la fonctions {instr[1]} : {fn_args_out}\nsorties reçues : {instr[3]}")

            # Ra :
            simulation_dict_data["ra"] = (cur_fn, cur_instr+1)
            simulation_dict_data["sp_before_fn"] = simulation_dict_data["sp"]

            # Inside the new function now
            simulation_dict_data["current_function"] = instr[1]
            simulation_dict_data["current_function_instruction"] = 0

            # Save ra and stack before the function in the stack
            simulation_dict_data["stack"].append( (".ra", 4, -1, simulation_dict_data["ra"]) )
            simulation_dict_data["stack"].append( (".sp_before_fn", 4, -1, simulation_dict_data["sp_before_fn"]) )
            simulation_dict_data["sp"] += 8

            # Préparation de l'espace pour les arguments en entrée:
            i: int
            arg: int | list[int] | str
            #
            for i in range(len(instr[2])):
                #
                arg = instr[2][i]
                #
                if isinstance(arg, int):    # tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
                    simulation_dict_data["stack"].append( (functions_arguments[cur_fn][0][i], 4, 0, arg) )
                    simulation_dict_data["sp"] += 4
                #
                elif isinstance(arg, list):
                    simulation_dict_data["stack"].append( (functions_arguments[cur_fn][0][i], 4*len(arg), 1, arg) )
                    simulation_dict_data["sp"] += 4 * len(arg)
                #
                else:  # var_name
                    var_type: int
                    where: int
                    var_idx: int
                    var_type, where, var_idx = find_if_variable_exists(simulation_dict_data=simulation_dict_data, var_name=arg)
                    #
                    if var_type < 0:
                        raise UserWarning(f"Erreur : Variable inconnue : `{arg}`")
                    #
                    tup: tuple = create_tuple_from_variable_name(simulation_dict_data=simulation_dict_data, var_name=arg)
                    #
                    simulation_dict_data["stack"].append( tup )
                    simulation_dict_data["sp"] += 4

            # Instructions de la fonction
            simulation_dict_data = aux_rec_traite_3_tests_runs(simulation_dict_data=simulation_dict_data)
            cur_fn = simulation_dict_data["current_function"]
            cur_instr = simulation_dict_data["current_function_instruction"]

            #
            if simulation_dict_data["ended"]:
                return simulation_dict_data

            #
            continue
        #
        elif instr[0] == "return" and cur_fn != "Main":
            #
            nb_out = len(instr[1])
            if nb_out != len(functions_arguments[cur_fn][1]):
                raise UserWarning(f"Erreur : pas le bon nombre d'arguments !\narguments demandés pour la fonctions {cur_fn} : {functions_arguments[cur_fn][1]}\narguments reçus : {instr[1]}")

            # Restauration des pointeurs
            sp_before_fn = simulation_dict_data["sp_before_fn"]
            return_address = simulation_dict_data["ra"]
            #
            simulation_dict_data["sp_before_fn"] = get_variable_value_from_test_run(simulation_dict_data=simulation_dict_data, var_name=".sp_before_fn")
            simulation_dict_data["ra"] = get_variable_value_from_test_run(simulation_dict_data=simulation_dict_data, var_name=".ra")
            #
            if sp_before_fn % 4 != 0:
                raise UserWarning(f"Erreur Système : sp_before_fn={sp_before_fn} n'est pas un multiple de 4 !!!")
            isp: int = sp_before_fn // 4
            rest_of_stack = simulation_dict_data["stack"][isp:]
            simulation_dict_data["stack"] = simulation_dict_data["stack"][:isp]
            simulation_dict_data["sp"] = sp_before_fn

            # Préparation de l'espace pour les arguments en sortie:
            for i in range(len(instr[1])):
                #
                arg = instr[1][i]
                #
                if isinstance(arg, int):    # tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
                    #
                    simulation_dict_data["stack"].append( (functions_arguments[cur_fn][1][i], 4, 0, arg) )
                    simulation_dict_data["sp"] += 4
                    #
                    continue
                #
                elif isinstance(arg, list):    # tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
                    #
                    simulation_dict_data["stack"].append( (functions_arguments[cur_fn][1][i], 4 * len(arg), 1, arg) )
                    simulation_dict_data["sp"] += 4 * len(arg)
                    #
                    continue
                #
                else:
                    #
                    var_type, where, var_idx = find_if_variable_exists(simulation_dict_data=simulation_dict_data, var_name=arg)
                    #
                    if var_type == -1:
                        # On va chercher dans la stack de la fonction qui allait être supprimé
                        good: bool = False
                        #
                        for rs in rest_of_stack:
                            if rs[0] == arg:
                                # Et donc on retourne par copie
                                simulation_dict_data["stack"].append( rs )
                                simulation_dict_data["sp"] += rs[1]
                                #
                                good = True
                                #
                                break
                        #
                        if not good:
                            #
                            raise UserWarning(f"Erreur : La variable `{arg}`  de retour de la fonction `{cur_fn}` n'a pas été trouvée !")
                        #
                        continue

            # On saute donc vers l'adresse de retour
            simulation_dict_data["current_function"] = return_address[0]
            simulation_dict_data["current_function_instruction"] = return_address[1]

            # On reva en haut
            return simulation_dict_data
        #
        elif instr[0] == "goto":
            #
            if instr[1] not in functions_labels[cur_fn]:
                raise UserWarning(f"Error : label `{instr[1]}` not found in function `{cur_fn}` !!!")
            #
            cur_instr = functions_blocks[cur_fn][functions_labels[cur_fn][instr[1]]][0]
            continue
        #
        elif instr[0] == "if":
            #
            value1: int
            value2: int
            #
            if isinstance(instr[2], int):
                value1 = instr[2]
            else:
                value1 = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[2])
            #
            if isinstance(instr[3], int):
                value2 = instr[3]
            else:
                value2 = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[3])
            #
            condition_value: bool = False
            #
            cond_type: str = instr[1].strip().replace("\"","")
            #
            if cond_type == "<":
                condition_value = value1 < value2
            #
            elif cond_type == "<=":
                condition_value = value1 <= value2
            #
            elif cond_type == ">":
                condition_value = value1 > value2
            #
            elif cond_type == ">=":
                condition_value = value1 >= value2
            #
            elif cond_type == "==":
                condition_value = value1 == value2
            #
            elif cond_type == "!=":
                condition_value = value1 != value2
            #
            else:
                raise UserWarning(f"Unknown if condition : `{cond_type}`")
            #
            if condition_value:
                #
                if instr[4] not in functions_labels[cur_fn]:
                    raise UserWarning(f"Error : label `{instr[4]}` not found in function `{cur_fn}` !!!")
                #
                cur_instr = functions_blocks[cur_fn][functions_labels[cur_fn][instr[4]]][0]
                continue
            #
            if len(instr) >= 6:
                #
                if instr[5] not in functions_labels[cur_fn]:
                    raise UserWarning(f"Error : label `{instr[5]}` not found in function `{cur_fn}` !!!")
                #
                cur_instr = functions_blocks[cur_fn][functions_labels[cur_fn][instr[5]]][0]
                continue
            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "exit" or (instr[0] == "return" and cur_fn == "Main"):
            # Fin du programme, si on est arrivé jusqu'ici, c'est que tout c'est bien passé
            simulation_dict_data["ended"] = True
            return simulation_dict_data
        #
        elif instr[0] == "print_str":
            #
            if INTERPRETE:
                print(instr[1].replace("\\n", "\n"), end="")
            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "print_int":
            #
            value: int = instr[1] if isinstance(instr[1], int) else get_value(simulation_dict_data=simulation_dict_data, var_name=instr[1])
            #
            if INTERPRETE:
                print(value)
            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "print_array":
            #
            tmp_value = get_variable_value_from_test_run(simulation_dict_data=simulation_dict_data, var_name=instr[1])
            #
            if isinstance(tmp_value, int):
                raise UserWarning(f"Erreur : print_array affiche un tableau, alors que `{instr[1]}` est un entier !")
            #
            if INTERPRETE:
                print(tmp_value)
            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "print":
            #
            tmp_value = get_variable_value_from_test_run(simulation_dict_data=simulation_dict_data, var_name=instr[1])
            #
            if INTERPRETE:
                print(tmp_value)
            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "read_int" or instr[0] == "read":
            #
            v: int = random.randint(0, 100)
            #
            if INTERPRETE:
                v = int(input(""))
            #
            set_value(simulation_dict_data=simulation_dict_data, var_name=instr[1], value=v)
            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "init_stack_int":
            #
            init_value: int = 0 if len(instr) <= 2 else instr[2]
            #
            simulation_dict_data["stack"].append( (instr[1], 4, 0, init_value) )
            simulation_dict_data["sp"] += 4
            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "init_stack_int_array":
            #
            arr_size: int = 0
            #
            if isinstance(instr[2], int):
                arr_size = instr[2]
            else:
                tmp_value = get_variable_value_from_test_run(simulation_dict_data=simulation_dict_data, var_name=instr[2])
                #
                if isinstance(tmp_value, list):
                    raise UserWarning(f"Erreur : On ne peut utiliser une variable de type tableau `{instr[2]}` pour préciser la taille d'un tableau !!!")
                #
                arr_size = tmp_value
            #
            init_arr: list[int] = [0] * arr_size
            #
            simulation_dict_data["stack"].append( (instr[1], 4 * arr_size, 1, init_arr) )
            simulation_dict_data["sp"] += 4 * arr_size
            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "free_stack":
            #
            #
            if isinstance(instr[1], list):  # Un groupe à libérer
                #
                idx_vars = [get_variable_stack_idx_from_test_run(simulation_dict_data=simulation_dict_data, var_name=vn) for vn in instr[1]]
                #
                idx_vars.sort(reverse=True)

                #
                idx_var: int
                for idx_var in idx_vars:
                    #
                    if idx_var < 0:
                        raise UserWarning(f"Erreur : essai de libération d'une variable qui n'existe pas dans la pile : `{instr[1]}`")
                    #
                    if idx_var == len(simulation_dict_data["stack"]):
                        simulation_dict_data["stack"].pop(-1)
                    #
                    else:
                        # tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
                        ltup = list(simulation_dict_data["stack"][idx_var])
                        ltup[0] = "."
                        ltup[2] = -1
                        simulation_dict_data["stack"][idx_var] = tuple(ltup)
                        #
            #
            elif isinstance(instr[1], str):   # un seul à libérer
                #
                idx_var = get_variable_stack_idx_from_test_run(simulation_dict_data=simulation_dict_data, var_name=instr[1])
                #
                if idx_var < 0:
                    raise UserWarning(f"Erreur : essai de libération d'une variable qui n'existe pas dans la pile : `{instr[1]}`")
                #
                if idx_var == len(simulation_dict_data["stack"]):
                    simulation_dict_data["stack"].pop(-1)
                #
                else:
                    # tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
                    ltup = list(simulation_dict_data["stack"][idx_var])
                    ltup[0] = "."
                    ltup[2] = -1
                    simulation_dict_data["stack"][idx_var] = tuple(ltup)
                    #

            # On en profite pour enlever tous ceux qui n'avaient pas pu l'être avant
            while simulation_dict_data["stack"] and simulation_dict_data["stack"][-1][2] == -1:
                simulation_dict_data["stack"].pop(-1)

            #
            cur_instr += 1
            continue
        #
        # elif instr[0] == "init_heap_int_array":
        #     #
        #     if get_variable_heap_idx_from_test_run(simulation_dict_data=simulation_dict_data, var_name=instr[1], error_if_not_found=False) >= 0:
        #         raise UserWarning(f"Erreur : le tableau {instr[1]} a déjà été initialisé sur le tas !")
        #     #
        #     arr_size = 0
        #     #
        #     if isinstance(instr[2], int):
        #         arr_size = instr[2]
        #     else:
        #         tmp_value = get_variable_value_from_test_run(simulation_dict_data=simulation_dict_data, var_name=instr[2])
        #         #
        #         if isinstance(tmp_value, list):
        #             raise UserWarning(f"Erreur : On ne peut utiliser une variable de type tableau `{instr[2]}` pour préciser la taille d'un tableau !!!")
        #         #
        #         arr_size = tmp_value
        #     #
        #     init_arr = [0] * arr_size
        #     #
        #     simulation_dict_data["heap"].append( (instr[1], 4 * arr_size, 1, init_arr) )
        #     #
        #     cur_instr += 1
        #     continue
        #
        elif instr[0] == "init_heap_int_array" or instr[0] == "init_heap_int_array_if_not_exists_or_increase_its_size_if_too_small": #
            #
            var_idx = get_variable_heap_idx_from_test_run(simulation_dict_data=simulation_dict_data, var_name=instr[1], error_if_not_found=False)
            #
            if var_idx < 0:
                # Create it
                #
                arr_size = 0
                #
                if isinstance(instr[2], int):
                    arr_size = instr[2]
                else:
                    tmp_value = get_variable_value_from_test_run(simulation_dict_data=simulation_dict_data, var_name=instr[2])
                    #
                    if isinstance(tmp_value, list):
                        raise UserWarning(f"Erreur : On ne peut utiliser une variable de type tableau `{instr[2]}` pour préciser la taille d'un tableau !!!")
                    #
                    arr_size = tmp_value
                #
                init_arr = [0] * arr_size
                #
                simulation_dict_data["heap"].append( (instr[1], 4 * arr_size, 1, init_arr) )
                #
                cur_instr += 1
                continue

            # If array already existed
            ltup = simulation_dict_data["heap"][var_idx]
            if len(ltup[3]) < arr_size:
                #
                # Le tableau existant est trop petit, il faut l'agrandir
                #
                ltup[3] = ltup[3] + [0] * arr_size - len(ltup[3])
                #
                simulation_dict_data["heap"][var_idx] = tuple(ltup)
            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "free_heap":
            #
            if isinstance(instr[1], list):  # Un groupe à libérer
                #
                idx_vars = [get_variable_heap_idx_from_test_run(simulation_dict_data=simulation_dict_data, var_name=vn) for vn in instr[1]]
                #
                idx_vars.sort(reverse=True)

                #
                idx_var
                for idx_var in idx_vars:
                    #
                    if idx_var < 0:
                        raise UserWarning(f"Erreur : essai de libération d'une variable qui n'existe pas dans le tas : `{instr[1]}`")
                    #
                    if idx_var == len(simulation_dict_data["heap"]):
                        simulation_dict_data["heap"].pop(-1)
                    #
                    else:
                        # tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
                        ltup = list(simulation_dict_data["heap"][idx_var])
                        ltup[0] = "."
                        ltup[2] = -1
                        simulation_dict_data["heap"][idx_var] = tuple(ltup)
                        #
            #
            elif isinstance(instr[1], str):   # un seul à libérer
                #
                idx_var = get_variable_heap_idx_from_test_run(simulation_dict_data=simulation_dict_data, var_name=instr[1])
                #
                if idx_var < 0:
                    raise UserWarning(f"Erreur : essai de libération d'une variable qui n'existe pas dans le tas : `{instr[1]}`")
                #
                if idx_var == len(simulation_dict_data["heap"]):
                    simulation_dict_data["heap"].pop(-1)
                #
                else:
                    # tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
                    ltup = list(simulation_dict_data["heap"][idx_var])
                    ltup[0] = "."
                    ltup[2] = -1
                    simulation_dict_data["heap"][idx_var] = tuple(ltup)
                    #

            # On en profite pour enlever tous ceux qui n'avaient pas pu l'être avant
            while simulation_dict_data["heap"] and simulation_dict_data["heap"][-1][2] == -1:
                simulation_dict_data["heap"].pop(-1)

            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "get_arr_value":

            # récupérer le tableau soit dans la pile, soit dans le tas, erreur si nulle part
            value = get_arr_value(simulation_dict_data=simulation_dict_data, var_name=instr[2], arr_sizes=instr[4] if len(instr) >= 5 else -1, arr_idx=instr[3])

            # tester un peu partout s'il y a une variable déjà existante pour accueillir la valeur, ou bien s'il faut en créer une nouvelle automatiquement dans la pile
            set_value(simulation_dict_data=simulation_dict_data, var_name=instr[1], value=value)

            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "set_arr_value":

            # récupérer la valeur, et vérifier si on donne une variable si elle existe bien vraiment
            value = 0
            if isinstance(instr[1], int):
                value = instr[1]
            else:
                value = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[1])

            # récupérer le tableau soit dans la pile, soit dans le tas, erreur si nulle part
            set_arr_value(simulation_dict_data=simulation_dict_data, var_name=instr[2], arr_sizes=instr[4] if len(instr) >= 5 else -1, arr_idx=instr[3], value=value)

            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "set_var" or instr[0] == "set_value":

            # récupérer la valeur, et vérifier si on donne une variable si elle existe bien vraimentvalue = 0
            if isinstance(instr[2], int):
                value = instr[2]
            else:
                value = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[2])

            # tester un peu partout s'il y a une variable déjà existante pour accueillir la valeur, ou bien s'il faut en créer une nouvelle automatiquement dans la pile
            set_value(simulation_dict_data=simulation_dict_data, var_name=instr[1], value=value)

            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "+":

            # récupérer la valeur, et vérifier si on donne des variables si elles existent bien vraiment
            value_1: int = 0
            value_2: int = 0
            #
            if isinstance(instr[2], int):
                value_1 = instr[2]
            else:
                value_1 = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[2])
            #
            if isinstance(instr[3], int):
                value_2 = instr[3]
            else:
                value_2 = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[3])

            #
            new_value: int = value_1 + value_2

            # tester un peu partout s'il y a une variable déjà existante pour accueillir la valeur, ou bien s'il faut en créer une nouvelle automatiquement dans la pile
            set_value(simulation_dict_data=simulation_dict_data, var_name=instr[1], value=new_value)

            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "-":

            # récupérer la valeur, et vérifier si on donne des variables si elles existent bien vraiment
            value_1 = 0
            value_2 = 0
            #
            if len(instr) >= 4:
                #
                if isinstance(instr[2], int):
                    value_1 = instr[2]
                else:
                    value_1 = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[2])
                #
                if isinstance(instr[3], int):
                    value_2 = instr[3]
                else:
                    value_2 = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[3])
            #
            elif len(instr) >= 3:
                #
                if isinstance(instr[2], int):
                    value_2 = instr[2]
                else:
                    value_2 = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[2])

            #
            new_value = value_1 - value_2

            # tester un peu partout s'il y a une variable déjà existante pour accueillir la valeur, ou bien s'il faut en créer une nouvelle automatiquement dans la pile
            set_value(simulation_dict_data=simulation_dict_data, var_name=instr[1], value=new_value)

            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "*":

            # récupérer la valeur, et vérifier si on donne des variables si elles existent bien vraiment
            value_1 = 0
            value_2 = 0
            #
            if isinstance(instr[2], int):
                value_1 = instr[2]
            else:
                value_1 = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[2])
            #
            if isinstance(instr[3], int):
                value_2 = instr[3]
            else:
                value_2 = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[3])

            #
            new_value = value_1 * value_2

            # tester un peu partout s'il y a une variable déjà existante pour accueillir la valeur, ou bien s'il faut en créer une nouvelle automatiquement dans la pile
            set_value(simulation_dict_data=simulation_dict_data, var_name=instr[1], value=new_value)

            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "/":

            # récupérer la valeur, et vérifier si on donne des variables si elles existent bien vraiment
            value_1 = 0
            value_2 = 0
            #
            if isinstance(instr[2], int):
                value_1 = instr[2]
            else:
                value_1 = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[2])
            #
            if isinstance(instr[3], int):
                value_2 = instr[3]
            else:
                value_2 = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[3])

            #
            if value_2 == 0:
                raise UserWarning(f"Erreur : division par zéro lors de l'instruction suivante !\n -> {instr}")

            #
            new_value = value_1 // value_2

            # tester un peu partout s'il y a une variable déjà existante pour accueillir la valeur, ou bien s'il faut en créer une nouvelle automatiquement dans la pile
            set_value(simulation_dict_data=simulation_dict_data, var_name=instr[1], value=new_value)

            #
            cur_instr += 1
            continue
        #
        elif instr[0] == "%":

            # récupérer la valeur, et vérifier si on donne des variables si elles existent bien vraiment
            value_1 = 0
            value_2 = 0
            #
            if isinstance(instr[2], int):
                value_1 = instr[2]
            else:
                value_1 = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[2])
            #
            if isinstance(instr[3], int):
                value_2 = instr[3]
            else:
                value_2 = get_value(simulation_dict_data=simulation_dict_data, var_name=instr[3])

            #
            if value_2 == 0:
                raise UserWarning(f"Erreur : division par zéro lors de l'instruction suivante !\n -> {instr}")

            #
            new_value = value_1 % value_2

            # tester un peu partout s'il y a une variable déjà existante pour accueillir la valeur, ou bien s'il faut en créer une nouvelle automatiquement dans la pile
            set_value(simulation_dict_data=simulation_dict_data, var_name=instr[1], value=new_value)

            #
            cur_instr += 1
            continue
        #
        else:  # Unkown instruction
            raise UserWarning(f"Erreur :\ninstruction de code intermédiaire inconnue : `{instr[0]}`")
    #
    return simulation_dict_data

#
def traite_3_tests_runs() -> None:

    #
    if DEBUG_CODE:
        print("\n\n\nTEST DU CODE : \n\n\n")

    # Initialisation simulation dict data
    simulation_dict_data: dict = {
        "global_variables": {}, # dict[nom_variable: str -> tuple[nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
        "stack": [],    # tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
        "heap": [],     # tuple[nom_variable: str, nb_octets: int, type: int (-1=libre, 0=variable, 1=tableau, 2=adresse vers variable dans la stack, 3=adresse vers variable dans global, 4=adresse vers tableau dans la stack, 5=adresse vers tableau dans le heap, 6=adresse vers tableau dans les variables globales), valeur_actuelle: int | list[int]]
        "current_function": "Main",
        "current_function_instruction": 0,
        "variables": {},
        "ended": False,
        "ra": ("Main", len(functions_loaded_instructions["Main"]) - 1),      # tuple[function_name: str, instruction_idx_in_this_function_name: int]
        "sp": 0,
        "sp_before_fn": 0
    }

    # On lance les tests récursifs qui vont tester tous les chemins possibles et vérifier l'état de la stack à la fin
    simulation_dict_data = aux_rec_traite_3_tests_runs(simulation_dict_data=simulation_dict_data)

#
def traite_print(function_name: str, loaded_instructions: list[str | tuple], blocks: dict[int, tuple[int, int, list[int], bool]], labels: dict[str, int], blocks_per_instruction: list[int]) -> None:

    #
    print(f"\n\nfunction {function_name} : \n")

    # Print instruction with blocks
    for i in range(len(loaded_instructions)):
        #
        cur_instr = loaded_instructions[i]
        #
        if i == 0 or blocks_per_instruction[i-1] != blocks_per_instruction[i]:
            #
            if blocks[blocks_per_instruction[i]][3]:
                print("[FINAL] ", end="")
            print(f"Block {blocks_per_instruction[i]} -> ", end="")
            print("(" + ", ".join([str(v) for v in blocks[blocks_per_instruction[i]][2]]) + ")")
        #
        if isinstance(cur_instr, str): # label
            #
            print(f"{blocks_per_instruction[i]} | {i}) {cur_instr}:")
        #
        else:
            #
            print(f"{blocks_per_instruction[i]} | {i}) {cur_instr}:")

    print("")

#
def traite_function(function_name: str) -> None:

    #
    if len(functions[function_name]) == 1:
        raise UserWarning(f"Error : Function {function_name} is empty !\nThere is even no returns !")

    #
    to_verify: list = []

    #
    labels: dict[str, int] = {}
    blocks: dict[int, tuple[int, int, list[int], bool]] = {}
    blocks_per_instruction: list[int] = []

    #
    traite_0_load_arguments(function_name=function_name)

    #
    traite_1_load_instructions(function_name=function_name, to_verify=to_verify, labels=labels)

    #
    for to_verif in to_verify:
        if to_verif[0] == "label_exists":
            if to_verif[1] not in labels:
                raise UserWarning(f"Error : a branch was detected to go into label {to_verif[1]}, but no such label was found in the function {function_name} !")

    #
    traite_2_detect_blocks(loaded_instructions=functions_loaded_instructions[function_name], labels=labels, blocks=blocks, blocks_per_instruction=blocks_per_instruction)

    #
    traite_2_5_blocks_per_instruction(loaded_instructions=functions_loaded_instructions[function_name], labels=labels, blocks=blocks, blocks_per_instruction=blocks_per_instruction)

    #
    functions_blocks[function_name] = blocks
    functions_blocks_per_instructions[function_name] = blocks_per_instruction
    functions_labels[function_name] = labels

    # Prints
    traite_print(function_name=function_name, loaded_instructions=functions_loaded_instructions[function_name], blocks=blocks, labels=labels, blocks_per_instruction=blocks_per_instruction)
    #

#
def export_function(cur_fn: str) -> None:
    #
    code_linux_kernel: str = f"{cur_fn}:"
    #
    code_rars: str = f"{cur_fn}:"
    #
    labels_to_verif: set[str] = set()
    #
    instr: tuple | str
    for instr in functions_loaded_instructions[cur_fn]:

        #
        if isinstance(instr, str):  # label
            #
            if instr in final_code_labels:
                raise UserWarning(f"Erreur : le label {instr} existe déjà !")
            #
            final_code_labels.add( instr )
            #
            code_linux_kernel += f"\n{instr}:"
            code_rars += f"\n{instr}:"
            #
            #
        elif instr[0] == "call": # Appel de fonction
            #
            if instr[1] not in functions_arguments:
                raise UserWarning(f"Erreur : appel à une fonction qui n'existe pas : `{instr[1]}`")
            #
            nb_in: int = len(instr[2])
            nb_out: int = len(instr[3])
            #
            fn_args_in: list[str] = functions_arguments[instr[1]][0]
            fn_args_out: list[str] = functions_arguments[instr[1]][1]
            #
            if nb_in != len(fn_args_in):
                raise UserWarning(f"Erreur : pas le bon nombre d'arguments !\narguments demandés en entrée pour la fonctions {instr[1]} : {fn_args_in}\narguments reçus : {instr[2]}")
            #
            if nb_out != len(fn_args_out):
                raise UserWarning(f"Erreur : pas le bon nombre d'arguments !\nsorties demandés pour la fonctions {instr[1]} : {fn_args_out}\nsorties reçues : {instr[3]}")

            txt = """

# 1 - Préparer les valeurs de sorties de la fonction
            """

            for i in range(len(functions_arguments[instr[1]][1])):

                label_test_heap: str = generate_label()
                label_fin: str = generate_label()
                label_existe_pas: str = generate_label()

                txt += f"""
# Pour i de 0 à nombre de valeurs à retourner

# Il faut vérifier si une variable avec le même nom existe déjà, dans ce cas, il faudra créer un pointeur et pas une vraie variable

# On commence d’abord par vérifier dans la pile

li a0, {get_var_code(functions_arguments[instr[1]][1][i])}	# Argument: Variable dont on veut vérifier l’existence
li a1, 0				# Argument: Pas d’erreurs
call get_var_addr_from_stack		# Fonction spéciale: Créée variable dans la pile
bne a1, zero, {label_test_heap}	# Si pas dans le stack, on teste dans la pile
mv t6, a0

# Là, on doit donc faire un pointeur vers une variable dans la stack

li a0, {get_var_code(functions_arguments[instr[1]][1][i])}	# Argument: Variable à créer
li a1, 3				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a0, t6				# Argument: Valeur de la variable (on init à 0)
call set_value_from_address		# Fonction spéciale: variable = value

j {label_fin}

{label_test_heap}:

# On vérifie donc dans le tas

li a0, {get_var_code(functions_arguments[instr[1]][1][i])}	# Argument: Variable dont on veut vérifier l’existence
li a1, 0				# Argument: Pas d’erreurs
call get_var_addr_from_heap		# Fonction spéciale: Créée variable dans la pile
bne a1, zero, {label_existe_pas}	# Si pas dans le stack, on teste dans la pile
mv t6, a0

# Là, on doit donc faire un pointeur vers une variable dans le tas

li a0, {get_var_code(functions_arguments[instr[1]][1][i])}	# Argument: Variable à créer
li a1, 4				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a0, t6				# Argument: Valeur de la variable (on init à 0)
call set_value_from_address		# Fonction spéciale: variable = value

j {label_fin}

{label_existe_pas}:
li a0, {get_var_code(functions_arguments[instr[1]][1][i])}	# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
li a1, 0				# Argument: Valeur de la variable (on init à 0)
call set_value_from_address		# Fonction spéciale: variable = value

{label_fin}:
                """

            txt += f"""
# 2 - Sauvegarder ".sp_before_fn" et ".ra" dans la pile

# Sauvegarde de sp:

li a0, {get_var_code(".sp_before_fn")}	# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a1, sp				# Argument: Valeur de la variable
call set_value_from_address		# Fonction spéciale: variable = value

# Sauvegarde de ra:

li a0, {get_var_code(".ra")}		# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a1, sp				# Argument: Valeur de la variable
call set_value_from_address		# Fonction spéciale: variable = value

# 3 - Charger tous les arguments dans la pile
            """

            for i in range(len(functions_arguments[instr[1]][0])):

                txt += """
# Pour i de 0 à nombre de valeurs en entrée

# Chargement de la valeur pour l’initialisation de la variable
                """

                if not isinstance(instr[2][i], str):
                    txt += f"""
# (si input_values[i] est un entier)
li a1, {instr[2][i]}		# Argument: Valeur pour la variable
                    """
                else:
                    txt += f"""
# (si input_values[i] est une chaîne de caractère)
li a0, {get_var_code(instr[2][i])}	# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t6, a0				# Argument: Valeur pour la variable
                    """

                txt += f"""
li a0, {get_var_code(functions_arguments[instr[1]][0][i])}	# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
mv a1, t6				# Argument: Valeur de la variable
call set_value_from_address		# Fonction spéciale: variable = value
"""

            txt += f"""
# 4 - Faire l’appel la fonction

call {instr[1]}
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "return" and cur_fn != "Main":
            #
            nb_out = len(instr[1])
            if nb_out != len(functions_arguments[cur_fn][1]):
                raise UserWarning(f"Erreur : pas le bon nombre d'arguments !\narguments demandés pour la fonctions {cur_fn} : {functions_arguments[cur_fn][1]}\narguments reçus : {instr[1]}")

            output_values = instr[1]

            txt = """

# 1 - Pour chacune des variables à retourner:
# A . Si même nom local que var de sortiet, il n’y a rien à faire
# B . Sinon, copier la variable locale vers la variable de retour prévue
"""

            for i in range(nb_out):

                label_fin = generate_label()

                txt += f"""
# Pour i de 0 à nombre de valeurs à retourner

# Comment récupérer le nom de la variable de sortie ? Par son index et grâce à la pile
li a0, {get_var_code(".sp_before_fn")}	# Argument: variable dont on veut la valeur
call get_var_idx_from_stack		# Fonction spéciale: récupère l’index de la variable
mv t6, a0				# On a maintenant la référence qu’il nous faut

li t0, {nb_out-i}
sub a0, t6, t0				# Argument: idx pour la variable que l’on souhaite
call get_var_addr_from_stack_idx	# Fonction spéciale: récupère l’addr depuis l’idx
mv t6, a0				# Copie de l’adresse, on en aura potentiellement besoin plus tard

# Argument: on a déjà en a0 l’adresse de la variable avec la sortie de la fn précédente
call get_var_name_from_addr		# Fonction spéciale: le nom de var depuis l’addr

li t0, {get_var_code(output_values[i])}
beq a0, t0, {label_fin}

# Donc si on est là, c’est qu’il faut faire la copie, les variables n’ont pas le même nom

# On va donc récupérer la valeur à copier
li a0, {get_var_code(output_values[i])}
call get_value				# Fonction spéciale: le nom de var depuis l’addr

mv a1, a0				# Argument: valeur à assigner
mv a0, t6				# Argument: adresse de la variable
call set_value_from_address		# Fonction spéciale: le nom de var depuis l’addr

{label_fin}:
                """

            txt += f"""
# 2 - Récupérer ".sp_before_fn" et ".ra" de la pile
# 3 - Mettre sp à la valeur de ".sp_before_fn" et ra à la valeurs de ".ra"

li a0, {get_var_code(".sp_before_fn")}	# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv sp, a0				# On reset sp

li a0, {get_var_code(".ra")}		# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv ra, a0				# On reset sp

# 4 - Sortir de la fonction

ret					# On sort de la fonction, pc revient vers ra
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "goto":
            #
            labels_to_verif.add(instr[1])

            #
            txt = f"j {instr[1]}"

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "if":

            condition = instr[1]
            value_1 = instr[2]
            value_2 = instr[3]

            label_success = instr[4]
            label_failure = instr[5] if len(instr) == 6 else None

            labels_to_verif.add(label_success)
            if label_failure is not None:
                labels_to_verif.add(label_success)

            #
            txt = """

# Chargement de la valeur 1
            """

            if not isinstance(value_1, str):
                txt += f"""
# (si value_1 est un entier)
li t0, {value_1}			# On charge immédiatement la valeur
                """

            else:

                txt += f"""
# (si value_1 est une chaîne de caractère)
li a0, {get_var_code(value_1)}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                """

            txt += """

# Chargement de la valeur 2
            """

            if not isinstance(value_2, str):
                txt += f"""
# (si value_2 est un entier)
li t1, {value_2}			# On charge immédiatement la valeur
                """

            else:

                txt += f"""
# (si value_2 est une chaîne de caractère)
li a0, {get_var_code(value_2)}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t1, a0				# le registre a0 contiendra la valeur récupérée
                """

            if condition == "==":
                txt += f"""
# (si condition est `==` )
beq t0, t1, {label_success}
                """

            elif condition == "!=":
                txt += f"""
# (si condition est `!=` )
bne t0, t1, {label_success}
                """

            elif condition == ">=":
                txt += f"""
# (si condition est `>=` )
bge t0, t1, {label_success}
                """

            elif condition == ">":
                txt += f"""
# (si condition est `>` )
bgt t0, t1, {label_success}
                """

            elif condition == "<=":
                txt += f"""
# (si condition est `<=` )
ble t0, t1, {label_success}
                """

            elif condition == "<":
                txt += f"""
# (si condition est `<` )
blt t0, t1, {label_success}
                """

            if label_failure is not None:
                txt += f"""
# (si LABEL_FAILURE )
j {label_failure}
                """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "exit" or (instr[0] == "return" and cur_fn == "Main"):

            code_de_sortie = instr[1]

            #
            txt = """
# Chargement de la valeur pour le code d’exit du programme
            """

            if not isinstance(code_de_sortie, str):

                txt += f"""
# (si code_de_sortie est un entier)
li a0, {code_de_sortie}		# Argument: Valeur pour la variable
                """

            else:

                txt += f"""
# (si code_de_sortie est une chaîne de caractère)
li a0, {get_var_code(code_de_sortie)}	# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
                """

            txt += """

call exit				# Fonction spéciale: on récup le type de la variable
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "print_str":

            print_msg = instr[1]

            #
            txt = f"""
la a1, {get_print_global_var(print_msg)}	# Argument: message
li a2, {len(print_msg)}		# Argument: taille du message
li a0, 1    				# file descriptor 1 (stdout)
li a7, {{SYSCALL_WRITE}}		# syscall number for write
ecall       				# make the system call
            """

            # TODO
            pass
            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "print_int":

            var_name = instr[1]

            #
            txt = f"""
li a0, {get_var_code(var_name)}		# Argument: Numéro de la variable
call print_int				# Fonction spéciale: affichage d’un entier

            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "print_array":

            var_name = instr[1]

            #
            txt = f"""
li a0, {get_var_code(var_name)}		# Argument: Numéro de la variable
call print_int_array			# Fonction spéciale: affichage d’un entier

            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "print":

            #
            var_name = instr[1]

            label1 = generate_label()
            label2 = generate_label()

            #
            txt = f"""
# On va récupérer le type de cette variable
li a0, {get_var_code(var_name)}		# Argument: Numéro de la variable
li a1, 1				# Argument: On fait les récursions, on veut que type valeur finale
call get_variable_type		# Fonction spéciale: on récup le type de la variable

# Selon le type de la variable, différents comportements:

li t0, 1
bne a1, t0, {label1}

# Si la variable est de type entier

li a0, {get_var_code(var_name)}		# Argument: Numéro de la variable
call print_int				# Fonction spéciale: affichage d’un entier

j {label2}				# Fin de si variable est entier

{label1}:
li t0, 2
bne a1, t0, {label2}			# Problème type var, on n’affiche rien.

# Sinon si la variable est de type tableau

li a0, {get_var_code(var_name)}		# Argument: Numéro de la variable
call print_int_array			# Fonction spéciale: affichage d’un entier

{label2}:

# Fin de ce bout de code, on passe à l’instruction suivante
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "read_int" or instr[0] == "read":

            #
            var_name = instr[1]

            #
            txt = f"""
# On lit la valeur depuis la console
call read_int				# Fonction spéciale: Lire depuis la console
mv a1, a0				# Argument: Valeur pour la variable

# On enregistre ensuite cette valeur dans une variable
li a0, {get_var_code(var_name)}		# Argument: Numéro de la variable
call set_value				# Fonction spéciale: variable = value
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "init_stack_int":

            var_name = instr[1]
            init_value = 0 if len(instr) == 2 else instr[2]

            #
            txt = f"""
li a0, {get_var_code(var_name)}		# Argument: Variable à créer
li a1, 1				# Argument: Type de la variable
li a2, 8				# Argument: Taille de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

mv t6, a0				# Sauvegarde de l’adresse de la variable qui vient d’être créée

# Chargement de la valeur pour l’initialisation de la variable
            """

            if not isinstance(init_value, str):
                txt += f"""
    # (si init_value est un entier)
    li a1, {init_value}			# Argument: Valeur pour la variable
                """
            else:
                txt += f"""
    # (si init_value est une chaîne de caractère)
    li a0, {get_var_code(init_value)}	# Argument: variable dont on veut la valeur
    call get_value				# Fonction spéciale: récupère la valeur de la variable
    mv a1, a0				# Argument: Valeur pour la variable
                """

            txt += """

mv a0, t6				# Argument: Variable dont on veut mettre la valeur
call set_value_from_address		# Fonction spéciale: variable = value
            """

            # TODO
            pass
            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "init_stack_int_array":

            #
            var_name = instr[1]
            arr_size = instr[2]

            #
            txt = """
# Chargement de la valeur pour la taille du tableau
            """

            if not isinstance(arr_size, str):
                txt += f"""
    # (si arr_size est un entier)
    li a2, {arr_size * 8}			# Argument: Taille du tableau en octets
                """

            else:

                txt += f"""
    # (si arr_size est une chaîne de caractère)
    li a0, {get_var_code(arr_size)}		# Argument: variable dont on veut la valeur
    call get_value				# Fonction spéciale: récupère la valeur de la variable
    li t0, 8				# On doit multiplier la taille du tableau par 8
    mul a2, a0, t0				# Argument: Taille du tableau en octets

                """

            txt += f"""
mv a3, a2				# Argument: Jusqu'où l’on va remplir le tableau

li a0, {get_var_code(var_name)}		# Argument: Variable à créer
li a1, 2				# Argument: Type de la variable
call init_stack_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse du tableau avec la sortie de la fn précédente
li a1, 0				# Argument: La valeur avec laquelle remplir le tableau
li a2, 0				# Argument: à partir d’où on remplit
call fill_array_from_address		# Fonction spéciale: Remplit le tableau
            """

            # TODO
            pass
            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "free_stack":

            var_name = instr[1]

            #
            txt = f"""
# 1 variable par 1 variable si tableau de variables à libérer : variable str dans var_name
li a0, {get_var_code(var_name)}		# Argument: Numéro de la variable à libérer
call free_stack			# Fonction spéciale: Libère la variable dans le tas
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "init_heap_int_array" or instr[0] == "init_heap_int_array_if_not_exists_or_increase_its_size_if_too_small":

            #
            var_name = instr[1]
            arr_size = instr[2]

            #
            txt = """
# Chargement de la valeur pour la taille du tableau
            """

            if not isinstance(arr_size, str):
                txt += f"""
# (si arr_size est un entier)
li a2, {arr_size * 8}			# Argument: Taille du tableau en octets
                """

            else:
                txt += f"""
# (si arr_size est une chaîne de caractère)
li a0, {get_var_code(arr_size)}		# Argument: variable dont on veut la valeur
call get_value				# Fonction spéciale: récupère la valeur de la variable
li t0, 8				# On doit multiplier la taille du tableau par 8
mul a2, a0, t0				# Argument: Taille du tableau en octets
                """

            txt += f"""
mv a3, a2				# Argument: Jusqu'où l’on va remplir le tableau

li a0, {get_var_code(var_name)}		# Argument: Variable à créer
li a1, 2				# Argument: Type de la variable
call init_heap_variable		# Fonction spéciale: Créée variable dans la pile

# Argument: on a déjà en a0 l’adresse du tableau avec la sortie de la fn précédente
li a1, 0				# Argument: La valeur avec laquelle remplir le tableau
li a2, 0				# Argument: à partir d’où on remplit
call fill_array_from_address		# Fonction spéciale: Remplit le tableau
            """

            # TODO
            pass
            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "free_heap":

            #
            var_name = instr[1]

            #
            txt = f"""
# 1 variable par 1 variable si tableau de variables à libérer : variable str dans var_name
li a0, {get_var_code(var_name)}		# Argument: Numéro de la variable à libérer
call free_heap				# Fonction spéciale: Libère la variable dans le tas
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "get_arr_value":

            output_var_name = instr[1]
            arr_var_name = instr[2]
            arr_size = instr[4] if len(instr) == 5 else None
            arr_idx = instr[3]

            if not isinstance(arr_idx, list):
                arr_idx = [arr_idx]

            #
            txt = """
# Calcul du vrai index du tableau (d’ailleurs, ici, ce n’est pas que des li, mais aussi des get_value, mais ils ne sont pas mis ici par soucis de clarté et de simplification du code)
            """

            if len(arr_idx) == 1:

                txt += """
# (si c’est un tableau avec accès avec 1 dimension ?)
                """

                if not isinstance(arr_idx[0], str):

                    txt += f"""
li a0, {arr_size[0]}
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[0])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
                """

            elif len(arr_idx) == 2:

                txt += """
# (si c’est un tableau avec accès avec 2 dimensions ?)
                """

                if not isinstance(arr_size[0], str):

                    txt += f"""
li s0, {arr_size[0]}			# Argument: 1ere taille du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[0])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s0, a0
                """

                if not isinstance(arr_size[1], str):

                    txt += f"""
li s1, {arr_size[1]}			# Argument: 2eme taille du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[1])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s1, a0
                """

                if not isinstance(arr_idx[0], str):

                    txt += f"""
li s2, {arr_idx[0]}			# Argument: 1er index du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_idx[0])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s2, a0
                """

                if not isinstance(arr_idx[0], str):

                    txt += f"""
li s3, {arr_idx[1]}			# Argument: 2eme index du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_idx[1])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s3, a0
                """

                txt += """

mv a0, s0
mv a1, s1
mv a2, s2
mv a3, s3
call array_2d_args_to_true_index	# Fonction spéciale: Calcule le vrai index du tableau
                """

            elif len(arr_idx) == 3:

                txt += """
# (si c’est un tableau avec accès avec 3 dimensions ?)
                """

                if not isinstance(arr_size[0], str):

                    txt += f"""
li s0, {arr_size[0]}			# Argument: 1ere taille du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[0])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s0, a0
                """

                if not isinstance(arr_size[1], str):

                    txt += f"""
li s1, {arr_size[1]}			# Argument: 2eme taille du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[1])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s1, a0
                """

                if not isinstance(arr_size[2], str):

                    txt += f"""
li s2, {arr_size[2]}			# Argument: 3eme taille du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[2])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s2, a0
                """

                if not isinstance(arr_idx[0], str):

                    txt += f"""
li s3, {arr_idx[0]}			# Argument: 1er index du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_idx[0])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s3, a0
                """

                if not isinstance(arr_idx[1], str):

                    txt += f"""
li s4, {arr_idx[1]}			# Argument: 2eme index du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_idx[1])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s4, a0
                """

                if not isinstance(arr_idx[2], str):

                    txt += f"""
li s5, {arr_idx[2]}			# Argument: 3eme index du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[0])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s5, a0
                """

                txt += """

mv a0, s0
mv a1, s1
mv a2, s2
mv a3, s3
mv a4, s4
mv a5, s5
call array_3d_args_to_true_index	# Fonction spéciale: Calcule le vrai index du tableau
                """

            else:
                raise UserWarning(f"Erreur : L'indexage sur des tableaux de plus de 3 dimensions n'est pas supporté !\nPour l'instruction : {instr}\n")

            txt += f"""
# Arrivé ici, le registre a0 doit mainte de la valeur du la vrai index du tableau voulue

# On va donc récupérer la valeur du tableau à l’index demandé
mv a1, a0				# Argument: Index du tableau
li a0, {get_var_code(arr_var_name)}	# Argument: Numéro de la variable de type tableau
call get_arr_value			# Fonction spéciale: Récupère une valeur à la case d’un tableau, le résultat est en a0

mv a1, a0				# Argument: Valeur
li a0, {get_var_code(output_var_name)}	# Argument: Variable dont on veut mettre une valeur
call set_value				# Fonction spéciale
            """

            # TODO
            pass
            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "set_arr_value":

            value = instr[1]
            arr_var_name = instr[2]
            arr_size = instr[4] if len(instr) == 5 else None
            arr_idx = instr[3]

            if not isinstance(arr_idx, list):
                arr_idx = [arr_idx]

            #
            txt = """
# Chargement de la valeur
            """

            if not isinstance(value, str):

                txt += f"""
    # (si value est un entier)
    li t6, {value}				# On charge immédiatement la valeur
                """

            else:

                txt += f"""
    # (si value est une chaîne de caractère)
    li a0, {get_var_code(value)}		# On prépare l’argument a0 pour la fonction spéciale
    call get_value				# Fonction spéciale: récupère la valeur de la variable
    mv t6, a0				# on sauvegarde et met de côté la valeur
                """

            #
            txt = """
# Calcul du vrai index du tableau (d’ailleurs, ici, ce n’est pas que des li, mais aussi des get_value, mais ils ne sont pas mis ici par soucis de clarté et de simplification du code)
            """

            if len(arr_idx) == 1:

                txt += """
# (si c’est un tableau avec accès avec 1 dimension ?)
                """

                if not isinstance(arr_idx[0], str):

                    txt += f"""
li a0, {arr_size[0]}
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[0])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
                """

            elif len(arr_idx) == 2:

                txt += """
# (si c’est un tableau avec accès avec 2 dimensions ?)
                """

                if not isinstance(arr_size[0], str):

                    txt += f"""
li s0, {arr_size[0]}			# Argument: 1ere taille du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[0])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s0, a0
                """

                if not isinstance(arr_size[1], str):

                    txt += f"""
li s1, {arr_size[1]}			# Argument: 2eme taille du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[1])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s1, a0
                """

                if not isinstance(arr_idx[0], str):

                    txt += f"""
li s2, {arr_idx[0]}			# Argument: 1er index du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_idx[0])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s2, a0
                """

                if not isinstance(arr_idx[0], str):

                    txt += f"""
li s3, {arr_idx[1]}			# Argument: 2eme index du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_idx[1])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s3, a0
                """

                txt += """

mv a0, s0
mv a1, s1
mv a2, s2
mv a3, s3
call array_2d_args_to_true_index	# Fonction spéciale: Calcule le vrai index du tableau
                """

            elif len(arr_idx) == 3:

                txt += """
# (si c’est un tableau avec accès avec 3 dimensions ?)
                """

                if not isinstance(arr_size[0], str):

                    txt += f"""
li s0, {arr_size[0]}			# Argument: 1ere taille du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[0])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s0, a0
                """

                if not isinstance(arr_size[1], str):

                    txt += f"""
li s1, {arr_size[1]}			# Argument: 2eme taille du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[1])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s1, a0
                """

                if not isinstance(arr_size[2], str):

                    txt += f"""
li s2, {arr_size[2]}			# Argument: 3eme taille du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[2])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s2, a0
                """

                if not isinstance(arr_idx[0], str):

                    txt += f"""
li s3, {arr_idx[0]}			# Argument: 1er index du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_idx[0])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s3, a0
                """

                if not isinstance(arr_idx[1], str):

                    txt += f"""
li s4, {arr_idx[1]}			# Argument: 2eme index du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_idx[1])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s4, a0
                """

                if not isinstance(arr_idx[2], str):

                    txt += f"""
li s5, {arr_idx[2]}			# Argument: 3eme index du tableau
                    """

                else:

                    txt += f"""
# (si value est une chaîne de caractère)
li a0, {get_var_code(arr_size[0])}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				    # Fonction spéciale: récupère la valeur de la variable
mv s5, a0
                """

                txt += """

mv a0, s0
mv a1, s1
mv a2, s2
mv a3, s3
mv a4, s4
mv a5, s5
call array_3d_args_to_true_index	# Fonction spéciale: Calcule le vrai index du tableau
                """

            else:
                raise UserWarning(f"Erreur : L'indexage sur des tableaux de plus de 3 dimensions n'est pas supporté !\nPour l'instruction : {instr}\n")

            txt += f"""
# Arrivé ici, le registre a0 doit mainte de la valeur du la vrai index du tableau voulue

# On va donc changer la valeur du tableau
mv a1, a0				# Argument: Index du tableau
li a0, {get_var_code(arr_var_name)}	# Argument: Numéro de la variable de type tableau
mv a2, t6				# Argument: Valeur à mettre à la case voulue du tableau
call set_arr_value			# Fonction spéciale: Met une valeur à la case d’un tableau
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "set_var" or instr[0] == "set_value":

            var_name = instr[1]
            value = instr[2]

            #
            txt = """
# Chargement de la valeur
            """

            if not isinstance(value, str):
                txt += f"""
# (si value_1 est un entier)
li t0, {value}			# On charge immédiatement la valeur
                """

            else:

                txt += f"""
# (si value_1 est une chaîne de caractère)
li a0, {get_var_code(value)}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                """

            txt += f"""
#
li a0, {get_var_code(var_name)}		# Argument: Variable dont on veut mettre une valeur
call set_value				# Fonction spéciale
            """

            # TODO
            pass
            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "+":

            output_var_name = instr[1]
            value_1 = instr[2]
            value_2 = instr[3]

            #
            txt = """
# Chargement de la valeur 1
            """

            if not isinstance(value_1, str):
                txt += f"""
# (si value_1 est un entier)
li t0, {value_1}			# On charge immédiatement la valeur
                """

            else:

                txt += f"""
# (si value_1 est une chaîne de caractère)
li a0, {get_var_code(value_1)}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                """

            txt += """

# Chargement de la valeur 2
            """

            if not isinstance(value_2, str):
                txt += f"""
    # (si value_2 est un entier)
    li t1, {value_2}			# On charge immédiatement la valeur
                """
            else:
                txt += f"""
    # (si value_2 est une chaîne de caractère)
    li a0, {get_var_code(value_2)}		# On prépare l’argument a0 pour la fonction spéciale
    call get_value				# Fonction spéciale: récupère la valeur de la variable
    mv t1, a0				# le registre a0 contiendra la valeur récupérée
                """

            txt += f"""
# Opération arithmétique
add a1, t0, t1				# On prépare l’argument a1 pour la fonction spéciale

#
li a0, {get_var_code(output_var_name)}	# On prépare l’argument a0 pour la fonction spéciale
call set_value				# Fonction spéciale
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "-" and len(instr) == 4:

            output_var_name = instr[1]
            value_1 = instr[2]
            value_2 = instr[3]

            #
            txt = """
# Chargement de la valeur 1
            """

            if not isinstance(value_1, str):
                txt += f"""
# (si value_1 est un entier)
li t0, {value_1}			# On charge immédiatement la valeur
                """

            else:

                txt += f"""
# (si value_1 est une chaîne de caractère)
li a0, {get_var_code(value_1)}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                """

            txt += """

# Chargement de la valeur 2
            """

            if not isinstance(value_2, str):
                txt += f"""
    # (si value_2 est un entier)
    li t1, {value_2}			# On charge immédiatement la valeur
                """
            else:
                txt += f"""
    # (si value_2 est une chaîne de caractère)
    li a0, {get_var_code(value_2)}		# On prépare l’argument a0 pour la fonction spéciale
    call get_value				# Fonction spéciale: récupère la valeur de la variable
    mv t1, a0				# le registre a0 contiendra la valeur récupérée
                """

            txt += f"""
# Opération arithmétique
sub a1, t0, t1				# On prépare l’argument a1 pour la fonction spéciale

#
li a0, {get_var_code(output_var_name)}	# On prépare l’argument a0 pour la fonction spéciale
call set_value				# Fonction spéciale
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))
#
        elif instr[0] == "-" and len(instr) == 3:

            output_var_name = instr[1]
            value_1 = instr[2]

            #
            txt = """
# Chargement de la valeur 1
            """

            if not isinstance(value_1, str):
                txt += f"""
# (si value_1 est un entier)
li t0, {value_1}			# On charge immédiatement la valeur
                """

            else:

                txt += f"""
# (si value_1 est une chaîne de caractère)
li a0, {get_var_code(value_1)}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                """

            txt += f"""
# Opération arithmétique
sub a1, zero, t1			# On prépare l’argument a1 pour la fonction spéciale

#
li a0, {get_var_code(output_var_name)}	# On prépare l’argument a0 pour la fonction spéciale
call set_value				# Fonction spéciale
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "*":

            output_var_name = instr[1]
            value_1 = instr[2]
            value_2 = instr[3]

            #
            txt = """
# Chargement de la valeur 1
            """

            if not isinstance(value_1, str):
                txt += f"""
# (si value_1 est un entier)
li t0, {value_1}			# On charge immédiatement la valeur
                """

            else:

                txt += f"""
# (si value_1 est une chaîne de caractère)
li a0, {get_var_code(value_1)}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                """

            txt += """

# Chargement de la valeur 2
            """

            if not isinstance(value_2, str):
                txt += f"""
    # (si value_2 est un entier)
    li t1, {value_2}			# On charge immédiatement la valeur
                """
            else:
                txt += f"""
    # (si value_2 est une chaîne de caractère)
    li a0, {get_var_code(value_2)}		# On prépare l’argument a0 pour la fonction spéciale
    call get_value				# Fonction spéciale: récupère la valeur de la variable
    mv t1, a0				# le registre a0 contiendra la valeur récupérée
                """

            txt += f"""
# Opération arithmétique
mul a1, t0, t1				# On prépare l’argument a1 pour la fonction spéciale

# On met bien la variable voulue à la bonne valeur
li a0, {get_var_code(output_var_name)}	# On prépare l’argument a0 pour la fonction spéciale
call set_value				# Fonction spéciale: variable = value
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "/":

            output_var_name = instr[1]
            value_1 = instr[2]
            value_2 = instr[3]

            #
            txt = """
# Chargement de la valeur 1
            """

            if not isinstance(value_1, str):
                txt += f"""
# (si value_1 est un entier)
li t0, {value_1}			# On charge immédiatement la valeur
                """

            else:

                txt += f"""
# (si value_1 est une chaîne de caractère)
li a0, {get_var_code(value_1)}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                """

            txt += """

# Chargement de la valeur 2
            """

            if not isinstance(value_2, str):
                txt += f"""
    # (si value_2 est un entier)
    li t1, {value_2}			# On charge immédiatement la valeur
                """
            else:
                txt += f"""
    # (si value_2 est une chaîne de caractère)
    li a0, {get_var_code(value_2)}		# On prépare l’argument a0 pour la fonction spéciale
    call get_value				# Fonction spéciale: récupère la valeur de la variable
    mv t1, a0				# le registre a0 contiendra la valeur récupérée
                """

            txt += f"""
# Vérification: test de division par 0
beq t1, zero, err_div_by_0

# Opération arithmétique
div a1, t0, t1				# On prépare l’argument a1 pour la fonction spéciale

#
li a0, {get_var_code(output_var_name)}	# On prépare l’argument a0 pour la fonction spéciale
call set_value				# Fonction spéciale: variable = value
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        elif instr[0] == "%":

            output_var_name = instr[1]
            value_1 = instr[2]
            value_2 = instr[3]

            #
            txt = """
# Chargement de la valeur 1
            """

            if not isinstance(value_1, str):
                txt += f"""
# (si value_1 est un entier)
li t0, {value_1}			# On charge immédiatement la valeur
                """

            else:

                txt += f"""
# (si value_1 est une chaîne de caractère)
li a0, {get_var_code(value_1)}		# On prépare l’argument a0 pour la fonction spéciale
call get_value				# Fonction spéciale: récupère la valeur de la variable
mv t0, a0				# le registre a0 contiendra la valeur récupérée
                """

            txt += """

# Chargement de la valeur 2
            """

            if not isinstance(value_2, str):
                txt += f"""
    # (si value_2 est un entier)
    li t1, {value_2}			# On charge immédiatement la valeur
                """
            else:
                txt += f"""
    # (si value_2 est une chaîne de caractère)
    li a0, {get_var_code(value_2)}		# On prépare l’argument a0 pour la fonction spéciale
    call get_value				# Fonction spéciale: récupère la valeur de la variable
    mv t1, a0				# le registre a0 contiendra la valeur récupérée
                """

            txt += f"""

# Vérification: test de division par 0
beq t1, zero, err_div_by_0

# Opération arithmétique
rem a1, t0, t1				# Argument: Valeur de la variable

# Changement de la valeur de la variable / Création d’une nouvelle variable dans la pile
li a0, {get_var_code(output_var_name)}	# Argument: Variable dont on change la valeur
call set_value				# Fonction spéciale: Changer/Créer une variable
            """

            #
            code_linux_kernel += "\n" + txt + "\n"
            code_rars += "\n" + txt + "\n"
            #
            code_linux_kernel = code_linux_kernel.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][0]))
            code_linux_kernel = code_linux_kernel.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][0]))
            #
            code_rars = code_rars.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            code_rars = code_rars.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            code_rars = code_rars.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            code_rars = code_rars.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            code_rars = code_rars.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))

        #
        else:  # Unkown instruction
            raise UserWarning(f"Erreur :\ninstruction de code intermédiaire inconnue : `{instr[0]}`")

    #
    functions_riscv_code_linux_kernel[cur_fn] = code_linux_kernel
    functions_riscv_code_rars[cur_fn] = code_rars

#
def export_print_global_vars() -> str:
    #
    final_code: str = ""

    #
    print_gv: str
    print_msg: str
    for print_msg in print_global_vars:
        #
        print_gv = print_global_vars[print_msg]
        #
        print_msg = print_msg.replace("\"", "")
        #
        final_code += f"""
    .align 3
    {print_gv}:
        .asciz \"{print_msg}\"

    """

    #
    return final_code

#
def export_final_code_linux_kernel() -> None:
    global var_code_id
    #
    final_code: str = ""
    #
    with open("options_linux_kernel.s", "r", encoding="utf-8") as f:
        final_code += "\n" + f.read() + "\n"
    #
    with open("riscv_intro_global_vars.s", "r", encoding="utf-8") as f:
        #
        txt = f.read()
        #
        txt = txt.replace("{space_nb_vars}", str(8 * var_code_id))
        #
        final_code += txt + "\n"
    #
    final_code += export_print_global_vars()
    #
    with open("riscv_intro_main.s", "r", encoding="utf-8") as f:
        final_code += "\n" + f.read() + "\n"
    #
    final_code += "\n\n" + functions_riscv_code_rars["Main"] + "\n\n"
    #
    fn_name: str
    for fn_name in functions_riscv_code_rars:
        #
        if fn_name == "Main":
            continue
        #
        final_code += "\n\n" + functions_riscv_code_rars[fn_name] + "\n\n"
    #
    path_codes: str = "functions_codes_riscv/"
    for path in os.listdir(path_codes):
        #
        with open(f"{path_codes}{path}", "r", encoding="utf-8") as f:
            #
            txt_func: str = f.read()
            txt_func = txt_func.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            txt_func = txt_func.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            txt_func = txt_func.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            txt_func = txt_func.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            txt_func = txt_func.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))
            #
            final_code += "\n\n" + txt_func + "\n\n"

    #
    with open("error_gestion.s", "r", encoding="utf-8") as f:
        final_code += "\n" + f.read() + "\n"

    #
    with open("code_riscv_linux_kernel.s", "w", encoding="utf-8") as f:
        f.write(final_code)

#
def export_final_code_rars() -> None:
    #
    global var_code_id
    #
    final_code: str = ""
    #
    with open("riscv_intro_global_vars.s", "r", encoding="utf-8") as f:
        #
        txt = f.read()
        #
        txt = txt.replace("{space_nb_vars}", str(8 * var_code_id))
        #
        final_code += txt + "\n"
    #
    final_code += export_print_global_vars()
    #
    with open("riscv_intro_main.s", "r", encoding="utf-8") as f:
        final_code += "\n" + f.read() + "\n"
    #
    final_code += "\n\n" + functions_riscv_code_rars["Main"] + "\n\n"
    #
    fn_name: str
    for fn_name in functions_riscv_code_rars:
        #
        if fn_name == "Main":
            continue
        #
        final_code += "\n\n" + functions_riscv_code_rars[fn_name] + "\n\n"
    #
    path_codes: str = "functions_codes_riscv/"
    for path in os.listdir(path_codes):
        #
        with open(f"{path_codes}{path}", "r", encoding="utf-8") as f:
            #
            txt_func: str = f.read()
            txt_func = txt_func.replace("{VARIABLES_TOTEM}", str(VARIABLES_TOTEM))
            txt_func = txt_func.replace("{SYSCALL_READ}", str(SYSCALL_NUMBERS["read"][1]))
            txt_func = txt_func.replace("{SYSCALL_WRITE}", str(SYSCALL_NUMBERS["write"][1]))
            txt_func = txt_func.replace("{SYSCALL_EXIT}", str(SYSCALL_NUMBERS["exit"][1]))
            txt_func = txt_func.replace("{SYSCALL_BREAK}", str(SYSCALL_NUMBERS["break"][1]))
            #
            final_code += "\n\n" + txt_func + "\n\n"

    #
    with open("error_gestion.s", "r", encoding="utf-8") as f:
        final_code += "\n" + f.read() + "\n"

    #
    final_code = final_code.replace(".align 3", "")

    #
    with open("code_riscv_rars.s", "w", encoding="utf-8") as f:
        f.write(final_code)

#
def export_final_code() -> None:
    #
    fn_name: str
    for fn_name in functions_loaded_instructions:
        export_function(fn_name)
    #
    export_final_code_linux_kernel()
    export_final_code_rars()


#
if __name__ == "__main__":
    #
    if len(sys.argv) != 2:
        raise UserWarning(f"SYNTAX : \n{sys.argv[0]} file_with_intermediate_code.txt")

    #
    if not os.path.exists(sys.argv[1]):
        #
        raise UserWarning(f"Path {sys.argv[1]} doesn't exists !")

    #
    with open(sys.argv[1], "r", encoding="utf-8") as f:
        txt: str = f.read()

    #
    instructions = [line for line in [line.strip() for line in txt.split("\n")] if not line.startswith("#") and len(line) > 0]

    #
    current_function: str = ""
    instruction: str = ""
    #
    for instruction in instructions:
        #
        if instruction.startswith("FUNCTION "):
            current_function = instruction[9:].strip()
            i = current_function.find(":")
            if i == -1:
                raise UserWarning(f"Syntax error : \n{instruction}")
            #
            current_function = current_function[:i].strip()
            #
            for c in current_function:
                if c not in ID_CHARS:
                    raise UserWarning(f"Error : function name is not good : {current_function}\nCannot have character {c} in function name !")
            #
            if current_function in functions:
                raise UserWarning(f"Erreur : Deux fonctions ont le même nom : `{current_function}` !")
            #
            functions[current_function] = []
        #
        if current_function == "":
            continue    # Ignore all the code that is not in a function
        #
        functions[current_function].append( instruction )

    #
    if "Main" not in functions:
        #
        raise UserWarning("Error: no Main function !")

    # On traite la fonction Main en premier
    traite_function("Main")

    #
    for function_name in functions:
        #
        if function_name == "Main":
            continue

        #
        traite_function(function_name)

    # Quelques runs de tests pour détecter les erreurs
    while (INTERPRETE and nb_tests_runs == 0) or (not INTERPRETE and nb_tests_runs < MAX_NB_TESTS_RUNS and get_percentage_of_explored_code() < EXPLORED_CODE_PERCENTAGE_GOAL[nb_tests_runs]):
        #
        nb_instructions_per_test_runs.append(0)
        #
        traite_3_tests_runs()
        #
        if nb_instructions_per_test_runs[nb_tests_runs] >= MAX_INSTRUCTIONS_PER_TESTS:
            if INTERPRETE:
                print(f"WARNING : Reached {MAX_INSTRUCTIONS_PER_TESTS} executed instructions, so the program stopped !\nThis can be caused by an infinite loop in the code, or because the code can really do a lot of calculus !")
            else:
                print(f"WARNING : Reached {MAX_INSTRUCTIONS_PER_TESTS} executed instructions for the test run n°{nb_tests_runs+1}, so the program stopped !\nThis can be caused by an infinite loop in the code, or because the code can really do a lot of calculus !")
        #
        nb_tests_runs += 1

    #
    if not INTERPRETE and nb_tests_runs > 0:
        print(f"\n\nAfter {nb_tests_runs} run of the code tested:\n  -> explored instructions : {get_percentage_of_explored_code()}% of total instructions\n  -> no major errors detected.")
        #
        if len(tests_runs_functions_explored) != len(functions_loaded_instructions):
            #
            fn_name: str
            for fn_name in functions_loaded_instructions:
                if fn_name not in tests_runs_functions_explored:
                    print(f"  /*\\ The function {fn_name} has not been explored !")
        #
        print("\n\n")

    #
    if not INTERPRETE:
        export_final_code()
