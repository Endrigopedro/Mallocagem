; arquivo parecido com um ".h" em C
; definições e constantes da implementação

; constantes que vão ser substituidas em tempo de montagem pelo compilador
; parecido com #define do C

; "struct" da alocação
BLOCK_SIZE_AND_USE equ  0
BLOCK_NEXT_POINTER equ  8
BLOCK_DATA equ  16
MIN_BLOCK_SIZE equ 24

; "struct" da lista encadeada
LIST_FIRST equ 0
LIST_END equ 8
LIST_SIZE equ 16

; máscaras e flags
FLAG_USED equ  0x1
SIZE_MASK equ  ~0x7
FLAG_PREV_USED equ 0x2