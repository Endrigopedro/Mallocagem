; constantes que vão ser substituidas em tempo de montagem pelo compilador
; parecido com #define do C

; "struct" da alocação
BLOCK_SIZE_AND_USE equ  0
BLOCK_NEXT_POINTER equ  8
BLOCK_DATA equ  16

; "struct" da lista
LIST_FIRST equ 0
LIST_END equ 8
LIST_SIZE equ 16

; máscaras e flags
FLAG_USED equ  0x1
SIZE_MASK equ  ~0x7


section .bss
    global list_manager
    global heap_start
    heap_start : resq 1  ; definir a priori como 0
    list_manager : resq 3


section .text
global setup_brk
global dismiss_brk
global memory_alloc
global memory_free

; funções da lista
global list_create
global nodo_create
global insert
global delete

; na primeira chamada ele trava o valor inicial na global heap_start
; nas demais chamadas ele retorna o valor do topo da brk , como se fosse um "get_brk"
setup_brk:
    push rbp 
    mov rbp, rsp

    mov rax, 12   ; 12 é a sycall de "brk"
    mov rdi, 0 
    syscall

    cmp QWORD [heap_start], 0
    jne _fim_setup_brk

    mov [heap_start], rax

_fim_setup_brk:
    pop rbp
    ret


; restaura pro começo 
dismiss_brk:
    push rbp
    mov rbp, rsp


    mov rdi, [heap_start]

    cmp rdi, 0
    je _fim_dismiss_brk  ; medida protetiva para o "dismiss" não ser chamado antes do setup

    mov rax, 12           
    syscall  ; rdi é o heap_start

_fim_dismiss_brk:
    pop rbp
    ret


; diminui o topo do brk removendo o ultimo bloco do brk se ele estiver livre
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



; memory_alloc:
; 1- find_free_block


; lista encadeada dos blocos livres
list_create:
    push rbp
    mov rbp, rsp

    call setup_brk         ;inica a heap e verifica se a inicialização funcionou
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

; parametro é o tamanho do bloco
nodo_create:
    push rbp
    mov rbp, rsp
    push rdi ; salve o tamanho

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

; parametro é a base do bloco que vai ser inserido
insert:
    push rbp
    mov rbp, rsp
    push rbx
    push rcx

    xor rbx, rbx ; nodo anterior
    mov rcx, [list_manager + LIST_FIRST] ; nodo atual

_traverse_loop_insert: ; percorre a lista procurando o proximo nodo e o anterior em relação ao que vai ser inserido
    cmp rcx, 0
    je _found_location_insert

    cmp rcx, rdi
    jg _found_location_insert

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

    pop rcx
    pop rbx
    pop rbp
    ret



; recebe a base do bloco que vai ser removido
delete:
    push rbp
    mov rbp, rsp
    push rbx
    push rcx

    xor rbx, rbx ; nodo anterior
    mov rcx, [list_manager + LIST_FIRST] ; nodo atual

_traverse_loop_delete: ; percorre a lista procurando o proximo nodo e o anterior em relação ao que vai ser inserido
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

; seção que diz ao linker que a pilha não deve ser executável
section .note.GNU-stack