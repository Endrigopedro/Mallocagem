CC = gcc
CFLAGS = -g -Wall

AS = nasm
ASFLAGS = -f elf64 -g

LDFLAGS = -no-pie


all: main

main: teste.o heap_api.o heap_utils.o
    @echo "Ligando (linking) os arquivos objeto..."
	# 2. ATUALIZADO: Inclui os dois arquivos .o na ligação
    $(CC) $(LDFLAGS) teste.o heap_api.o heap_utils.o -o main
    @echo "Executável 'main' criado com sucesso!"


teste.o: teste.c
    @echo "Compilando o código C..."
    $(CC) $(CFLAGS) -c $< -o $@


heap_api.o: heap_api.s
    @echo "Montando (assembling) a API da heap..."
    $(AS) $(ASFLAGS) $< -o $@

heap_utils.o: heap_utils.s
    @echo "Montando (assembling) os utilitários da heap..."
    $(AS) $(ASFLAGS) $< -o $@


.PHONY: clean
clean:
    @echo "Limpando arquivos compilados..."
	# 6. ATUALIZADO: Limpa os novos arquivos .o
    rm -f main teste.o heap_api.o heap_utils.o