; arquivo com as funções auxiliares da heap

; globais de heap.s
section .bss
    extern list_manager
    extern heap_start

section .text
    global list_create
    global nodo_create
    global insert_nodo
    global delete_nodo
    global merge_block


; lista encadeada dos blocos livres
list_create:
    push rbp
    mov rbp, rsp

    call setup_brk  ; inica a heap e verifica se a inicialização funcionou
    cmp rax, -1            
    je _allocation_failed
    cmp rax, 0             
    je _allocation_failed

    mov qword [list_manager + LIST_FIRST], 0
    mov qword [list_manager + LIST_END], 0
    mov qword [list_manager + LIST_SIZE], 0
    jmp _list_create_end
    
_allocation_failed:
    mov rax, -1

_list_create_end:
    pop rbp
    ret



; @param tamanho do bloco
nodo_create:
    push rbp
    mov rbp, rsp
    push rdi ; salva o tamanho

    cmp rdi, 0
    je _empty_nodo

    call setup_brk
    mov rbx, rax ; guarda o antigo topo
    pop rdi ; recupera o tamanho do bloco

    add rdi, rax ; guarda o novo topo em rdi

    mov rax, 12 
    syscall

    cmp rdi, rax
    jne _nodo_allocation_faliled

    mov rax, rbx ; retorna o começo do novo bloco

    jmp _end_nodo_create
    
_empty_nodo:
    pop rdi
_nodo_allocation_faliled:
    mov rax, -1

_end_nodo_create:
    pop rbp
    ret



; @param base do bloco que vai ser inserido
insert_nodo:
    push rbp
    mov rbp, rsp
    push rbx
    push rcx
    push r12                
    push r13                

    ; obtem o tamanho do novo bloco (em rdi) para ordenar
    mov r12, [rdi + BLOCK_SIZE_AND_USE]
    and r12, SIZE_MASK      ; r12 = new_size (tamanho do bloco a inserir)

    xor rbx, rbx ; nodo anterior
    mov rcx, [list_manager + LIST_FIRST] ; nodo atual


_traverse_loop_insert: 
    cmp rcx, 0
    je _found_location_insert

    mov r13, [rcx + BLOCK_SIZE_AND_USE]
    and r13, SIZE_MASK      ;  r13 = current_size (tamanho do bloco atual da lista)

    cmp r12, r13            ; if (new_size > current_size)
    jg _found_location_insert ; encontrou a posição (inserir antes do 'rcx', pois é maior)

    mov rbx, rcx ; se não achou passa para o proximo nodo
    mov rcx, [rbx + BLOCK_NEXT_POINTER]
    jmp _traverse_loop_insert

_found_location_insert:
    mov [rdi + BLOCK_NEXT_POINTER], rcx

    cmp rbx, 0
    je _insert_at_head

    mov [rbx + BLOCK_NEXT_POINTER], rdi
    jmp update_list

; atualiza a cabeça da lista
_insert_at_head:
    mov [list_manager + LIST_FIRST], rdi

update_list:
    cmp rcx, 0
    jne _skip_update

    mov [list_manager + LIST_END], rdi

_skip_update:
    add qword [list_manager + LIST_SIZE], 1 ; atualiza a lista

    ; chamar a função de juntar dois blocos livres seguidos

    pop r13                 
    pop r12                
    pop rcx
    pop rbx
    pop rbp
    ret



; @param a base do bloco que vai ser removido
delete_nodo:
    push rbp
    mov rbp, rsp
    push rbx
    push rcx

    xor rbx, rbx ; nodo anterior
    mov rcx, [list_manager + LIST_FIRST] ; nodo atual

_traverse_loop_delete: ; percorre a lista procurando o anterior em relação ao que vai ser inserido
    cmp rcx, 0
    je _found_location_delete

    cmp rcx, rdi
    je _found_location_delete

    mov rbx, rcx ; se não achou passa para o proximo nodo
    mov rcx, [rbx + BLOCK_NEXT_POINTER]
    jmp _traverse_loop_delete

_found_location_delete:

    cmp rcx, 0
    je _delete_cleanup

    mov rcx, [rcx + BLOCK_NEXT_POINTER]

    cmp rbx, 0
    je _delete_at_head

    mov [rbx + BLOCK_NEXT_POINTER], rcx
    jmp _delete_end

_delete_at_head:
    mov [list_manager + LIST_FIRST], rcx

_delete_end:
    cmp rcx, 0
    jne _skip_delete_end

    mov [list_manager + LIST_END], rbx

_skip_delete_end:
    sub qword [list_manager + LIST_SIZE], 1

_delete_cleanup:
    pop rcx
    pop rbx
    pop rbp
    ret



; se possível, junta o bloco atual B com o bloco seguinte C ou o bloco anterior A
; @param ponteiro para o header do bloco B (assume que o bit USE é 0)
; retorna o ponteiro do novo bloco juntado (A + B + C)
merge_block:
    push rbp
    mov rbp, rsp

    push rbx ; Salva registradores callee-saved 
    push r12
    push r13
    push r14
    push r15

    mov rbx, [rdi + BLOCK_SIZE_AND_USE] ; rbx = header_B (com USO=0)
    mov r10, rbx
    and r10, SIZE_MASK      ; r10 = tamanho_B

    ; verificar bloco C (bloco para frente)
    lea r11, [rdi + r10]    ; r11 = ponteiro_C (potencial)

    ; checar se o bloco C não estaria para fora da heap (além de brk)
    push rdi                ; salva rdi (ponteiro_B) 
    call setup_brk          ; rax = topo atual da heap (brk)
    pop rdi                 ; restaura rdi 
    cmp r11, rax            ; compara ponteiro_C com o brk
    jge _check_prev         ; se C está no 'brk' ou depois, ele não é válido 

    ; agora é seguro ler o header de C
    mov r12, [r11]          ; r12 = header_C
    
    test r12, FLAG_USED
    jnz _check_prev         ; se C estiver em USO, pula para checar o bloco A

    ; juntar B e C, para isso remover c da lista encadeada dos livres
    push rdi                ; salva ponteiro_B
    mov rdi, r11            ; rdi = ponteiro_C
    call delete_nodo        ; delete_nodo(ponteiro_C)
    pop rdi                 ; recupera ponteiro_B

    ; Calcular novo tamanho (B+C)
    mov r13, r12            
    and r13, SIZE_MASK      ; r13 = tamanho_C
    add r10, r13            ; r10 = tamanho_B + tamanho_C (novo tamanho total)

    and rbx, ~SIZE_MASK     ; Limpa o tamanho antigo
    or rbx, r10             ; rbx = tamanho (B + C)
    mov [rdi + BLOCK_SIZE_AND_USE], rbx


_check_prev:

    test rbx, FLAG_PREV_USED    ; se o bloco B for o primeiro da heap, a flag PREV_USED com certeza será 1 para a verificação fazer sentido
    jnz _end_merge              ; se PREV_USED = 1, então A não está livre e não precisa fazer merge

    ; percorrer a heap desde o início para encontrar A.
    mov rsi, [heap_start]       ; rsi = ponteiro_iterador (inicia no começo da heap)
    mov r14, rdi                ; r14 = ponteiro_B 

_find_prev_loop:

    mov rax, [rsi + BLOCK_SIZE_AND_USE] ; rax = header_atual
    mov r15, rax
    and r15, SIZE_MASK      ; r15 = tamanho_atual
    
    lea rdx, [rsi + r15]    ; rdx = ponteiro_proximo_bloco
    
    cmp rdx, r14            ; verifica se o próximo bloco é o bloco B
    je _found_prev_block    ; se for, então o bloco A é o atual (o rsi)

    mov rsi, rdx            
    jmp _find_prev_loop     ; continua o loop

_found_prev_block:

    ; remove A da lista encadeada
    mov rdi, rsi            ; rdi = ponteiro_A
    call delete_nodo        ; delete_nodo(ponteiro_A)
    
    add r10, r15            ; r10 = tamanho_A + tamanho_B_ou_BC
    
    ; atualizar o header_A 
    and rax, ~SIZE_MASK     ; rax = flags de A
    or rax, r10             ; rax = novo header (flags_A + tamanho_total)
    mov [rsi], rax          ; Escreve o novo header em A
    
    mov rdi, rsi            ; O ponteiro do bloco final é rsi (ponteiro_A)

_end_merge:
    ; atualizar o bit PREV_USE do próximo bloco
    mov rax, [rdi + BLOCK_SIZE_AND_USE] 
    and rax, SIZE_MASK      ; rax = tamanho
    
    lea r11, [rdi + rax]    ; r11 = ponteiro do bloco seguinte (C ou D)
    
    ; checagem de limite da heap para D 
    push rdi                
    call setup_brk          ; rax = brk
    pop rdi                 
    cmp r11, rax            ; compara ponteiro_D com o brk
    jge _skip_prev_use_update 

    ; agora é seguro ler e escrever no header de D
    mov r12, [r11]          ; r12 = header do bloco seguinte
    and r12, ~FLAG_PREV_USED    ; zera o bit PREV_USE 
    mov [r11], r12          ; sobrescreve com o header certo

_skip_prev_use_update:      
    mov rax, rdi            ; valor de retorno é o header do novo bloco

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret


; diminui o topo do brk sobrescrevendo o valor de brk
; @param o novo topo da pilha
contract_brk:
    push rbp
    mov rbp, rsp

    cmp rdi, 0
    je _fim_contract_brk  ; medida protetiva para o "contract" não ser chamado antes do setup


    mov rax, 12           
    syscall  ; rdi é parâmetro

_fim_contract_brk:
    pop rbp
    ret