; constantes que vão ser substituidas em tempo de montagem pelo compilador
; parecido com #define do C

; "struct" da alocação
BLOCK_SIZE_AND_USE equ  0
BLOCK_NEXT_POINTER equ  8
BLOCK_DATA equ  16


; "struct" da lista encadeada
LIST_FIRST equ 0
LIST_END equ 8
LIST_SIZE equ 16

; máscaras e flags
FLAG_USED equ  0x1
SIZE_MASK equ  ~0x7
FLAG_PREV_USED equ 0x2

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

; funções auxiliares importadas da heap_utils.s
extern list_create
extern nodo_create
extern insert_nodo
extern delete_nodo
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


; restaura pro começo 
dismiss_brk:
    push rbp
    mov rbp, rsp


    mov rdi, [heap_start]

    cmp rdi, 0
    je _end_dismiss_brk:  ; medida protetiva para o "dismiss" não ser chamado antes do setup

    mov rax, 12           
    syscall  ; rdi é o heap_start

_end_dismiss_brk:
    pop rbp
    ret


; memory_alloc


; seção que diz ao linker que a pilha não deve ser executável
section .note.GNU-stack