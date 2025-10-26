; implementação das funções principais da heap

%include "heap_const.inc"

section .bss
    global list_manager
    global heap_start

    heap_start : resq 1 ; valor "inválido" para brk, útil para verificar se foi inicializado
    list_manager : resq 3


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


; na primeira chamada ele trava o valor inicial na global heap_start
; nas demais chamadas ele retorna o valor do topo da brk , como se fosse um "get_brk"
setup_brk:
    push rbp 
    mov rbp, rsp

    mov rax, 12   ; 12 é a sycall de "brk"
    mov rdi, 0 
    syscall

    cmp QWORD [heap_start], 0
    jne _end_setup_brk

    mov [heap_start], rax

_end_setup_brk:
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



; seção que diz ao linker que a pilha não deve ser executável
section .note.GNU-stack