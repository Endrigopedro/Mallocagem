; arquivo com as funções auxiliares da heap

%include "heap_const.inc" 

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
    global calculate_block_size
    global find_worst_fit_block
    global split_block
    global find_prev_block
    global extend_heap
    global finalize_block
    global contract_brk

    global is_valid_header

    extern setup_brk

    global find_best_fit_block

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
; retorna o começo do novo bloco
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
    and r12, SIZE_MASK ; r12 = new_size (tamanho do bloco a inserir)

    xor rbx, rbx ; nodo anterior
    mov rcx, [list_manager + LIST_FIRST] ; nodo atual


_traverse_loop_insert: 
    cmp rcx, 0
    je _found_location_insert

    mov r13, [rcx + BLOCK_SIZE_AND_USE]
    and r13, SIZE_MASK ; r13 = current_size (tamanho do bloco atual da lista)

    cmp r12, r13 ; if (new_size > current_size)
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
    and r10, SIZE_MASK ; r10 = tamanho_B

    ; verificar bloco C (bloco para frente)
    lea r11, [rdi + r10] ; r11 = ponteiro_C (potencial)

    ; checar se o bloco C não estaria para fora da heap (além de brk)
    call setup_brk ; rax = topo atual da heap (brk)
    cmp r11, rax ; compara ponteiro_C com o brk
    jge _check_prev ; se C está no 'brk' ou depois, ele não é válido 

    ; agora é seguro ler o header de C
    mov r12, [r11] ; r12 = header_C
    
    test r12, FLAG_USED
    jnz _check_prev ; se C estiver em USO, pula para checar o bloco A

    ; juntar B e C, para isso remover c da lista encadeada dos livres
    push rdi ; salva ponteiro_B
    mov rdi, r11 ; rdi = ponteiro_C
    call delete_nodo ; delete_nodo(ponteiro_C)
    pop rdi ; recupera ponteiro_B

    ; Calcular novo tamanho (B+C)
    mov r13, r12            
    and r13, SIZE_MASK ; r13 = tamanho_C
    add r10, r13 ; r10 = tamanho_B + tamanho_C (novo tamanho total)

    and rbx, ~SIZE_MASK ; Limpa o tamanho antigo
    or rbx, r10 ; rbx = tamanho (B + C)
    mov [rdi + BLOCK_SIZE_AND_USE], rbx


_check_prev:

    test rbx, FLAG_PREV_USED ; se o bloco B for o primeiro da heap, a flag PREV_USED com certeza será 1 para a verificação fazer sentido
    jnz _end_merge ; se PREV_USED = 1, então A não está livre e não precisa fazer merge


    call find_prev_block ; rax = ponteiro_A (ou 0 se não houver)
    cmp rax, 0
    je _end_merge ; se não achar não faz merge
    
    mov rsi, rax ; rsi = ponteiro_A
    mov rax, [rsi + BLOCK_SIZE_AND_USE] ; rax = header_A
    mov r15, rax
    and r15, SIZE_MASK ; r15 = tamanho_A
    
    ; remove A da lista encadeada
    mov rdi, rsi ; rdi = ponteiro_A
    call delete_nodo ; delete_nodo(ponteiro_A)
    
    add r10, r15 ; r10 = tamanho_A + tamanho_B_ou_BC
    
    ; atualizar o header_A 
    and rax, ~SIZE_MASK ; rax = flags de A
    or rax, r10 ; rax = novo header (flags_A + tamanho_total)
    mov [rsi], rax          
    
    mov rdi, rsi ; o ponteiro do bloco final é rsi (ponteiro_A)
    
_end_merge:
    ; atualizar o bit PREV_USE do próximo bloco
    mov rax, [rdi + BLOCK_SIZE_AND_USE] 
    and rax, SIZE_MASK ; rax = tamanho
    
    lea r11, [rdi + rax] ; r11 = ponteiro do bloco seguinte (C ou D)
    
    ; checagem de limite da heap para D              
    call setup_brk ; rax = brk              
    cmp r11, rax ; compara ponteiro_D com o brk
    jge _skip_prev_use_update 

    ; agora é seguro ler e escrever no header de D
    mov r12, [r11] ; r12 = header do bloco seguinte
    and r12, ~FLAG_PREV_USED ; zera o bit PREV_USE 
    mov [r11], r12 ; sobrescreve com o header certo

_skip_prev_use_update:      
    mov rax, rdi ; valor de retorno é o header do novo bloco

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
    je _fim_contract_brk ; medida protetiva para o "contract" não ser chamado antes do setup


    mov rax, 12           
    syscall ; rdi é parâmetro

_fim_contract_brk:
    pop rbp
    ret

; @param tamanho de dados solicitado
; retorna o tamanho de blocos que realmente vai ser alocado, com os metadados e arredondamento
calculate_block_size:
push rbp
    mov rbp, rsp

    add rdi, BLOCK_DATA ; rdi = soliticado + metadados

    cmp rdi, MIN_BLOCK_SIZE ; verifica se o rdi tem o mínimo necessário (medida de segurança para rdi negativo)
    jge _align_size
    mov rdi, MIN_BLOCK_SIZE 

_align_size:
    add rdi, 7 ; arredonda pro menor multiplo de 8 maior ou igual rdi
    and rdi, ~7
    
    mov rax, rdi
    pop rbp
    ret 


; @param tamanho real do bloco solicitado
; retorna ponteiro pro header do bloco encontrado ou 0 se não for válido
; a lista encadeada está ordenada por tamanho por isso ele pega o primeiro elemento da lista
find_worst_fit_block:
    push rbp
    mov rbp, rsp
    push rbx
    push rcx

    mov rbx, [list_manager + LIST_FIRST] ; o primeiro da lista encadeada é o maior bloco livre
    
    cmp rbx, 0 ; verifica se a lista está vazia
    je _not_found

    mov rcx, [rbx + BLOCK_SIZE_AND_USE]
    and rcx, SIZE_MASK ; rcx = tamanho_maior_bloco
    cmp rcx, rdi ; if tamanho_maior_bloco >= tamanho_necessario
    jl _not_found           

    mov rax, rbx ; retorna o ponteiro do bloco encontrado
    jmp _found

_not_found:
    xor rax, rax ; Retorna 0 (NULL)

_found:
    pop rcx
    pop rbx
    pop rbp
    ret


; @param rdi tamanho real do bloco solicitado
; retorna ponteiro pro header do bloco encontrado ou 0 se não for válido
; a lista está ordenada do MAIOR para o MENOR
find_best_fit_block:
    push rbp
    mov rbp, rsp
    push rbx
    push rcx
    push r11

    mov rbx, [list_manager + LIST_FIRST] ; rbx = iterador (começa no MAIOR)
    mov r11, 0 ; r11 = best_so_far (inicia em 0/NULL)
    
_loop_best_fit:
    cmp rbx, 0              ; Chegou ao fim da lista?
    je _best_fit_end_loop   ; Se sim, paramos de procurar

    ; Pega o tamanho do bloco atual
    mov rcx, [rbx + BLOCK_SIZE_AND_USE]
    and rcx, SIZE_MASK      ; rcx = tamanho_bloco_atual

    ; Compara o tamanho atual com o necessário
    cmp rcx, rdi            ; if (tamanho_bloco_atual < tamanho_necessario)
    jl _best_fit_end_loop   ; Se for MENOR, para. (Tudo depois será menor ainda)

    ; Se for >=, é um candidato. Salva e continua.
    mov r11, rbx            ; r11 = "melhor" candidato até agora
    
    ; Avança para o próximo bloco (que é menor)
    mov rbx, [rbx + BLOCK_NEXT_POINTER]
    jmp _loop_best_fit      ; E tenta de novo

_best_fit_end_loop:
    ; O último candidato salvo em r11 é o menor que coube.
    mov rax, r11            ; Retorna o ponteiro (ou 0 se nunca achou um)
    
    pop r11
    pop rcx
    pop rbx
    pop rbp
    ret

; divide um bloco livre que vai ser usado para alocar um dado quando esse bloco é maior que o necessário
; @param rdi ponteiro para o bloco grande 
; @param rsi tamanho total que vai ser alocado
; retorna ponteiro para o bloco alocado (msm que o rdi)
split_block:
    push rbp
    mov rbp, rsp
    push rbx
    push r10
    push r11
    push r12

    mov rbx, rdi ; rbx = ponteiro_bloco_original
    mov r10, rsi ; r10 = tamanho_necessario (para alocar)

    ; calcula tamanho do resto
    mov r11, [rbx + BLOCK_SIZE_AND_USE] ; r11 = header_original (com flags)
    mov r12, r11
    and r12, SIZE_MASK ; r12 = tamanho_original_total
    sub r12, r10 ; r12 = tamanho_resto

    cmp r12, MIN_BLOCK_SIZE
    jl _split_done ; se for menor que o minimo, não divide, aloca o bloco inteiro

    
    mov rax, r11 ; rax = header_original
    and rax, ~SIZE_MASK     
    or rax, r10 ; novo tamanho (tamanho_necessario)
    mov [rbx + BLOCK_SIZE_AND_USE], rax

    lea rdi, [rbx + r10] ; rdi = ponteiro_novo_bloco_livre
    mov rax, r12 ; rax = tamanho_resto
    or rax, FLAG_PREV_USED ; seta PREV_USO=1 (pois o bloco anterior é o que alocamos)
    mov [rdi + BLOCK_SIZE_AND_USE], rax

    call insert_nodo ; insert_nodo(ponteiro_novo_bloco_livre)
    jmp _split_done

_split_done:
    mov rax, rbx ; guarda o valor de retorno
    pop r12
    pop r11
    pop r10
    pop rbx
    pop rbp
    ret



; percorre a heap desde o início e encontra o bloco imediatamente anterior ao alvo, retornando esse endereço
; @param endereço alvo 
find_prev_block:
    push rbp
    mov rbp, rsp
    push rbx
    push rcx
    push rdx
    
    mov rsi, [heap_start] ; rsi = iterador (ponteiro_bloco_atual)
    mov rcx, rdi ; rcx = endereco_alvo
    xor rax, rax ; rax = ponteiro_anterior (inicia em 0)

    cmp rsi, rcx ; caso de borda em que o alvo é o primeiro bloco
    je _find_prev_done  

_find_prev_loop:
    cmp rsi, rcx
    jg _find_prev_invalid

    mov rbx, [rsi + BLOCK_SIZE_AND_USE] ; rbx = header_atual
    and rbx, SIZE_MASK ; rbx = tamanho_atual
    
    lea rdx, [rsi + rbx] ; rdx = ponteiro_proximo_bloco
    
    cmp rdx, rcx ; verifica se o próximo bloco é o alvo
    je _found_prev          
    
    mov rsi, rdx            
    jmp _find_prev_loop     

_found_prev:
    mov rax, rsi ; Retorna o ponteiro do bloco anterior
    jmp _find_prev_done

_find_prev_invalid:
    xor rax, rax
    
_find_prev_done:
    pop rdx
    pop rcx
    pop rbx
    pop rbp
    ret


; aloca um novo bloco no final da heap. Se o último bloco da heap estiver livre ele dá merge com o novo alocado
; @param tamanho total do bloco necessário
; retorna ponteiro para o novo bloco, ou -1 em falha
extend_heap:
    push rbp
    mov rbp, rsp
    push rbx
    push r10
    push r11
    push r12
    push r13

    mov r10, rdi ; r10 = tamanho_total_necessario
    
    call setup_brk
    cmp rax, -1
    je _alloc_failed
    
    push rax ; salva o brk na pilha
    mov rdi, rax ; rdi = brk
    call find_prev_block
    pop rbx ; rbx = brk 
    
    mov r11, rax ; r11 = ponteiro_ultimo_bloco (ou 0 se a heap estiver vazia)
    
    cmp r11, 0 ; verifica heap vazia
    je _extend_top           
    
    mov r12, [r11 + BLOCK_SIZE_AND_USE] ; r12 = header_ultimo_bloco
    
    test r12, FLAG_USED
    jnz _extend_top ; se o último está em uso então é só extender o topo

_merge_top: ; o último bloco está livre e podemos estendê-lo.
    mov rdi, r11
    call delete_nodo ; remove o último bloco da lista livre
    
    mov r13, r12
    and r13, SIZE_MASK ; r13 = tamanho_ultimo_bloco
    mov rdi, r10 ; rdi = tamanho_total_necessario
    sub rdi, r13 ; rdi = tamanho_extra (necessario - atual)
    
    call nodo_create
    cmp rax, -1
    je _alloc_failed       
    
    and r12, ~SIZE_MASK     
    or r12, r10 ; define o novo tamanho total (tamanho_necessario)
    mov [r11 + BLOCK_SIZE_AND_USE], r12 ; atualiza o header
    
    mov rax, r11 ; guarda o valor de retorno
    jmp _alloc_success

_extend_top:
    mov rdi, r10 ; rdi = tamanho_total_necessario
    call nodo_create
    cmp rax, -1
    je _alloc_failed
    
    mov r13, r10 ; r13 = tamanho_total
    or r13, FLAG_PREV_USED ; seta a flag de "PREV_USE"
    mov [rax + BLOCK_SIZE_AND_USE], r13 ; Escreve o header (tamanho + PREV_USO=1)
    
    jmp _alloc_success
_alloc_failed:
    mov rax, -1
_alloc_success:
    pop r13
    pop r12
    pop r11
    pop r10
    pop rbx
    pop rbp
    ret



; seta o bit de USE do bloco e atualiza o PREV_USE do próximo bloco
; @param ponteiro para o bloco que acabamos de alocar
finalize_block:
    push rbp
    mov rbp, rsp
    push rbx
    push rcx

    ; seta o bit USE no nosso bloco
    mov rbx, [rdi + BLOCK_SIZE_AND_USE]
    or rbx, FLAG_USED
    mov qword [rdi + BLOCK_SIZE_AND_USE], rbx

    ; atualiza o bit PREV_USE do bloco seguinte
    and rbx, SIZE_MASK ; rbx = tamanho_deste_bloco
    lea rcx, [rdi + rbx] ; rcx = ponteiro_bloco_seguinte
        
    call setup_brk ; rax = topo_da_heap
    cmp rcx, rax ; if ponteiro_seguinte >= brk
    jge _finalize_done ; se sim, não há bloco seguinte.

    mov rax, [rcx + BLOCK_SIZE_AND_USE]
    or rax, FLAG_PREV_USED ; seta o bit PREV_USE=1
    mov [rcx + BLOCK_SIZE_AND_USE], rax
    
_finalize_done:
    pop rcx
    pop rbx
    pop rbp
    ret


; Verifica se um ponteiro é um header de bloco válido
; usando a função find_prev_block
; @param rdi ponteiro para o header que queremos validar
is_valid_header:
    push rbp
    mov rbp, rsp
    push rbx
    push rcx
    push rdx
    
    mov rcx, rdi ; rcx = potential_header 
    
    call find_prev_block ; rax = ponteiro_anterior (ou 0)
    
    cmp rax, 0
    jne _check_prev_block ; rax != 0, encontramos um bloco anterior

    ; verifica se é o primeiro bloco da heap
    mov rbx, [heap_start]
    cmp rcx, rbx            
    je _valid_header        
    jmp _invalid_header     

_check_prev_block:
    mov rbx, [rax + BLOCK_SIZE_AND_USE] ; rbx = header_prev_block
    and rbx, SIZE_MASK ; rbx = tamanho_prev_block
    
    lea rdx, [rax + rbx] ; rdx = prev_block + tamanho_prev_block
    
    cmp rdx, rcx ; if ( (prev + size) == potential_header )
    je _valid_header        
    jmp _invalid_header     

_valid_header:
    mov rax, 1
    jmp _validate_done

_invalid_header:
    xor rax, rax

_validate_done:
    pop rdx
    pop rcx
    pop rbx
    pop rbp
    ret