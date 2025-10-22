#include <stdio.h>
#include <unistd.h>

extern void* setup_brk();
extern void dismiss_brk();
extern unsigned long int heap_start;

int main() {

    printf("COMEÇANDO O TRABALHO DE SB -- printf de debug");


    printf("setup_brk: %p\n", (void*)setup_brk());
    printf("valor de heap_start: %p\n", (void*)heap_start);
    printf("%p \n", (void*)setup_brk());

    sbrk(256);
    printf("brk modificado: %p \n", (void*)setup_brk());

    printf("dismiss_brk()\n");
    dismiss_brk();
    printf("valor de heap_start: %p\n", (void*)heap_start);

    printf("%p \n", (void*)setup_brk());


    return 0;
}