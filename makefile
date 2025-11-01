CC = gcc
CFLAGS = -g -Wall

AS = nasm
ASFLAGS = -f elf64 -g

LDFLAGS = -no-pie -z noexecstack

OBJS = main_bst.o bst.o heap.o heap_utils.o

ASM_DEPS = heap_const.inc


all: main

main: $(OBJS)
	@echo "Ligando (linking) os arquivos objeto..."
	$(CC) $(LDFLAGS) $(OBJS) -o main
	@echo "Executável 'main' criado com sucesso!"

main_bst.o: main_bst.c bst.h
	@echo "Compilando o código C..."
	$(CC) $(CFLAGS) -c $< -o $@

bst.o: bst.c bst.h
	@echo "Compilando o código C (bst)..."
	$(CC) $(CFLAGS) -c $< -o $@

heap.o: heap.s $(ASM_DEPS)
	@echo "Montando (assembling) a API da heap..."
	$(AS) $(ASFLAGS) $< -o $@

heap_utils.o: heap_utils.s $(ASM_DEPS)
	@echo "Montando (assembling) os utilitários da heap..."
	$(AS) $(ASFLAGS) $< -o $@

.PHONY: clean
clean:
	@echo "Limpando arquivos compilados..."
	rm -f main $(OBJS)

