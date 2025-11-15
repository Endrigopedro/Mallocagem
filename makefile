CC = gcc
CFLAGS = -g -Wall

AS = nasm
ASFLAGS = -f elf64 -g -I$(SRC_ASM_DIR)/

LDFLAGS = -no-pie -z noexecstack


SRC_C_DIR = script_teste
SRC_ASM_DIR = heap_implementation

OBJS_ALL = main_bst.o bst.o heap.o heap_utils.o main.o
OBJS_COMMON = heap.o heap_utils.o
OBJS_BST = main_bst.o bst.o
OBJS_TEST = main.o

ASM_DEPS = $(SRC_ASM_DIR)/heap_const.inc


all: main main_bst

main: $(OBJS_TEST) $(OBJS_COMMON)
	@echo "Ligando (linking) os arquivos objeto..."
	$(CC) $(LDFLAGS) $(OBJS_TEST) $(OBJS_COMMON) -o main
	@echo "Executável 'main' criado com sucesso!"

main_bst: $(OBJS_BST) $(OBJS_COMMON)
	@echo "Ligando (linking) os arquivos objeto..."
	$(CC) $(LDFLAGS) $(OBJS_BST) $(OBJS_COMMON) -o main_bst
	@echo "Executável 'main_bst' criado com sucesso!"

main.o: $(SRC_C_DIR)/main.c
	@echo "Compilando o código C..."
	$(CC) $(CFLAGS) -c $< -o $@

main_bst.o: $(SRC_C_DIR)/main_bst.c $(SRC_C_DIR)/bst.h
	@echo "Compilando o código C..."
	$(CC) $(CFLAGS) -c $< -o $@

bst.o: $(SRC_C_DIR)/bst.c $(SRC_C_DIR)/bst.h
	@echo "Compilando o código C (bst)..."
	$(CC) $(CFLAGS) -c $< -o $@

heap.o: $(SRC_ASM_DIR)/heap.s $(ASM_DEPS)
	@echo "Montando (assembling) a API da heap..."
	$(AS) $(ASFLAGS) $< -o $@

heap_utils.o: $(SRC_ASM_DIR)/heap_utils.s $(ASM_DEPS)
	@echo "Montando (assembling) os utilitários da heap..."
	$(AS) $(ASFLAGS) $< -o $@

.PHONY: clean
clean:
	@echo "Limpando arquivos compilados..."
	rm -f main main_bst $(OBJS_ALL)