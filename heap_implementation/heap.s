; implementação das funções principais da heap

%include "heap_const.inc"

section .bss
    global list_manager
    global heap_start
    global init_list

    heap_start : resq 1 ; valor "inválido" para brk, útil para verificar se foi inicializado
    list_manager : resq 3
    init_list : resq 1

section .text
global setup_brk
global dismiss_brk
global memory_alloc
global memory_free

; funções auxiliares para a lista encadeada e 
extern list_create
extern nodo_create
extern insert_nodo
extern delete_nodo

; funções auxiliares para o malloc
extern calculate_block_size
extern find_worst_fit_block
extern split_block
extern find_prev_block
extern extend_heap
extern finalize_block

; funções auxiliares para o free
extern merge_block
extern contract_brk
extern is_valid_header


; na primeira chamada ele trava o valor inicial na global heap_start
; nas demais chamadas ele retorna o valor do topo da brk , como se fosse um "get_brk"
setup_brk:
    push rbp 
    push rdi
    push rcx ; é alterado pela syscall
    push r11 ; é alterado pela syscall
    mov rbp, rsp

    mov rax, 12   ; 12 é a sycall de "brk"
    mov rdi, 0 
    syscall

    cmp QWORD [heap_start], 0
    jne _end_setup_brk

    mov [heap_start], rax

_end_setup_brk:
    pop r11
    pop rcx
    pop rdi
    pop rbp
    ret


; restaura brk para o começo 
dismiss_brk:
    push rbp
    mov rbp, rsp


    mov rdi, [heap_start]

    cmp rdi, 0
    je _end_dismiss_brk  ; medida protetiva para o "dismiss" não ser chamado antes do setup

    mov rax, 12           
    syscall  ; rdi é o heap_start

_end_dismiss_brk:
    pop rbp
    ret



; aloca bytes na heap
; @param número de bytes solicitados
; retorna ponteiro para a área de dados, ou 0 em falha
memory_alloc:
    push rbp
    mov rbp, rsp
    push rbx
    push r12

    cmp rdi, 0
    jle _alloc_failed     ; se bytes <= 0, retorna falha (0)

    cmp qword [init_list], 1
    je _init_done

    call list_create
    cmp rax, -1
    je _alloc_failed

    mov qword [init_list], 1

_init_done:
    call calculate_block_size
    mov r12, rax            ; r12 = tamanho_total_necessario

    mov rdi, r12
    call find_worst_fit_block  ; tenta encontrar um bloco livre

    cmp rax, 0
    jne _block_found

_no_block_found:
    mov rdi, r12            ; rdi = tamanho_total_necessario
    call extend_heap
    cmp rax, -1
    je _alloc_failed
    mov rbx, rax            ; rbx = ponteiro_novo_bloco
    jmp _finalize

_block_found:
    mov rbx, rax            ; rbx = ponteiro_bloco_encontrado
    mov rdi, rbx
    call delete_nodo  ; remove da lista encadeada dos livres
    
    mov rdi, rbx
    mov rsi, r12            ; rsi = tamanho_total_necessario

    call split_block  ; se possível ele divide o bloco alocado em dois (o que vai ser usado e o que não)

_finalize:
    mov rdi, rbx            ; rdi = ponteiro_bloco_alocado
    call finalize_block   ; marca o bloco como "em uso" e o próximo com "PREV_USE"
    
    lea rax, [rbx + BLOCK_DATA]
    jmp _alloc_done

_alloc_failed:
    xor rax, rax            ; retorna 0 

_alloc_done:
    pop r12
    pop rbx
    pop rbp
    ret

; desaloca bytes na heap
; @param ponteiro para o inicio do bloco de dados
; retorna ponteiro para a área de dados, ou 0 em falha
memory_free:
    push rbp
    mov rbp, rsp
    push rbx
    push r10

    cmp rdi, 0
    je _invalid_pointer

    ; verifica se ponteiro >= brk
    call setup_brk
    cmp rdi, rax 
    jge _invalid_pointer

    ; verifica se ponteiro < primeiro_bloco
    mov rsi, [heap_start]
    add rsi, BLOCK_DATA
    cmp rdi, rsi ; ponteiro 
    jl _invalid_pointer

    ; verifica se o ponteiro aponta para um header
    lea rbx, [rdi - BLOCK_DATA] ; rbx = potential_header
    push rdi                    
    mov rdi, rbx                
    call is_valid_header
    pop rdi                     
    cmp rax, 0                  
    je _invalid_pointer         

    ; verifica se o bloco está já está como livre (evitar double free)
    lea rbx, [rdi - BLOCK_DATA]
    mov rax, [rbx + BLOCK_SIZE_AND_USE] 
    
    test rax, FLAG_USED         
    jz _invalid_pointer         

    ; vai pro começo do bloco (agora rdi = header_ptr)
    sub rdi, BLOCK_DATA

    ; pega o header
    mov rbx, [rdi + BLOCK_SIZE_AND_USE] 
    mov r10, rbx
    and r10, SIZE_MASK      ; r10 = tamanho_B

    ; verifica se é o topo
    lea r10, [rdi + r10]
    call setup_brk
    cmp rax, r10 ; 
    je _free_top

    jmp _end_free

_free_top:
    call merge_block ; se o bloco anterior ao topo estiver livre, junta os dois e libera memoria
    mov rdi, rax
    call contract_brk
    jmp _valid_pointer

_end_free:
    mov rbx, [rdi + BLOCK_SIZE_AND_USE]
    and rbx, ~FLAG_USED
    mov [rdi + BLOCK_SIZE_AND_USE], rbx
    call merge_block 
    mov rdi, rax
    ; insere o bloco na lista
    call insert_nodo   

_valid_pointer:
    mov rax, 1
    jmp _end_free_top

_invalid_pointer:
    mov rax, 0

_end_free_top:
    pop r10
    pop rbx
    pop rbp
    ret 


; seção que diz ao linker que a pilha não deve ser executável
section .note.GNU-stack