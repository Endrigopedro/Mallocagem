CC = gcc
CFLAGS = -g -Wall

AS = nasm
ASFLAGS = -f elf64 -g

LDFLAGS = -no-pie


all: main


main: teste.o heap.o
	@echo "Ligando (linking) os arquivos objeto..."
	$(CC) $(LDFLAGS) teste.o heap.o -o main
	@echo "Executável 'main' criado com sucesso!"


teste.o: teste.c
	@echo "Compilando o código C..."
	$(CC) $(CFLAGS) -c $< -o $@


heap.o: heap.s
	@echo "Montando (assembling) o código Assembly..."
	$(AS) $(ASFLAGS) $< -o $@


.PHONY: clean
clean:
	@echo "Limpando arquivos compilados..."
	rm -f main teste.o heap.o