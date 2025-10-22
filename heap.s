; constantes que vão ser substituidas em tempo de montagem pelo compilador
; parecido com #define do C

; "struct" da alocação
BLOCO_TAMANHO_E_USO equ  0
BLOCO_PONTEIRO_PROXIMO equ  8
BLOCO_DADOS equ  16

; máscaras e flags
FLAG_OCUPADO equ  0x1
MASCARA_TAMANHO equ  ~0x7


section .bss
    global heap_start
    heap_start : resq 0  ; definir a priori como 0


section .text
global setup_brk
global dsimiss_brk
global memory_alloc
global memory_free


; na primeira chamada ele trava o valor inicial na global heap_start
; nas demais chamadas ele retorna o valor do topo da brk , como se fosse um "get_brk"
_setup_brk:
    push rbp 
    mov rbp, rsp

    mov rax, 12   ; 12 é a sycall de "brk"
    mov rdi, 0 
    syscall

    cmp [heap_start], 0
    jne _fim_setup_brk

    mov [heap_start], rax

_fim_setup_brk:
    pop rbp
    ret


; restaura pro começo ou tira o ultimo bloco?
_dismiss_brk:



