; constantes que vão ser substituidas em tempo de montagem pelo compilador
; parecido com #define do C

; "struct" da alocação
BLOCK_SIZE_AND_USE equ  0
BLOCK_NEXT_POINTER equ  8
BLOCK_DATA equ  16

; máscaras e flags
FLAG_USED equ  0x1
SIZE_MASK equ  ~0x7


section .bss
    global heap_start
    heap_start : resq 0  ; definir a priori como 0


section .text
global setup_brk
global dismiss_brk
global memory_alloc
global memory_free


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
    jne _fim_contract_brk  ; medida protetiva para o "contract" não ser chamado antes do setup


    mov rax, 12           
    syscall  ; rdi é parâmetro

_fim_contract_brk:
    pop rbp
    ret



; memory_alloc:
; 1- find_free_block



; seção que diz ao linker que a pilha não deve ser executável
section .note.GNU-stack

