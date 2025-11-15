#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include "bst.h"

// Protótipos da Biblioteca Assembly
extern void* setup_brk();
extern unsigned long heap_start;

// Nossas funções principais da biblioteca
extern void* memory_alloc(unsigned long size);
extern int memory_free(void* ptr);

// Estrutura da lista para debug
extern unsigned long list_manager[3];
#define LIST_FIRST list_manager[0]
#define LIST_END   list_manager[1]
#define LIST_SIZE  list_manager[2]

// Função para embaralhar um array usada para preencher a bst
void shuffle(int *array, size_t n) {
    if (n > 1) {
        for (size_t i = 0; i < n - 1; i++) {
            size_t j = i + rand() / (RAND_MAX / (n - i) + 1);
            int temp = array[j];
            array[j] = array[i];
            array[i] = temp;
        }
    }
}


int main() {

    printf("Inicio do teste com a bst -- printf de debug\n");

    printf("Teste de inserir e remover alguns elementos:\n\n");

    void *brk_antes = setup_brk();

    struct tree_t *t = tree_create();
    if (t == NULL) {
        printf("tree_create falhou\n");
        return 1;
    }

    // Preenche a bst com dados para verificar se os dados não são corrompidos
    tree_insert(t, 5, "world");
    tree_insert(t, 32, "!");
    tree_insert(t, 1, "hello");
    tree_insert(t, 100, "!");
    tree_insert(t, 24, "!");

    void *brk_depois = setup_brk();

    printf("Brk antes da alocação: %p\n", brk_antes);
    printf("Brk depois da alocação: %p\n\n", brk_depois);

    printf("Dados guardados na bst:\n");
    print_tree(t->root, 1);
    printf("\n");

    printf("Removendo alguns elementos:\n\n");
                
    // Libera alguns nodos da bst com dados para verificar se os dados não são corrompidos
    tree_delete(t, 100);
    tree_delete(t, 24);

    brk_depois = setup_brk();

    printf("Brk antes da remoção: %p\n", brk_antes);
    printf("Brk depois da remoção: %p\n\n", brk_depois);

    printf("Dados após a remoção de alguns nodos:\n");
    print_tree(t->root, 1);
    printf("\n");

    printf("Liberando o restante dos nodos\n");

    free_tree(t->root);
    memory_free(t);

    brk_depois = setup_brk();

    printf("Brk no inicio: %p\n", brk_antes);
    printf("Brk no final: %p\n\n", brk_depois);


    printf("Teste de estresse, inserir muitos elementos na heap\n\n");

    struct tree_t *t2 = tree_create();
    if (t == NULL) {
        printf("tree_create falhou\n");
        return 1;
    }

    srand(time(NULL));

    int key;
    char data[50];

    int chaves_parte_1[1000];
    for (int i = 0; i < 1000; i++) {
        chaves_parte_1[i] = i;
    }
    shuffle(chaves_parte_1, 1000);

    printf("Parte 1: Alocação de 1000 nodos\n");
    // preenche a bst com números aleatórios
    for(int i = 0; i < 1000; i++){
        key = chaves_parte_1[i];
        sprintf(data, "dado-%d", i);
        tree_insert(t2, key, data);
    }
    printf("Parte 1 concluída \n\n");
    printf("Tamanho da Free List: %lu (Esperado: 0)\n", LIST_SIZE);
    printf("Topo atual do BRK: %p\n", setup_brk());
    printf("\n");

    printf("Parte 2: Liberando alguns nodos\n");
    // deleta elementos aleatórios da bst
    for(int i = 0; i < 1000; i++){
        if(i % 2 == 0)
            tree_delete(t2, chaves_parte_1[i]);
    }
    printf("Tamanho da Free List: %lu (Esperado: 500)\n", LIST_SIZE);
    printf("Topo atual do BRK: %p (Não deve ter mudado)\n", setup_brk());
    printf("Parte 2 concluída \n\n");

    printf("Parte 3: Alocação de mais nodos\n");
    brk_antes = setup_brk();
    printf("BRK ANTES da Re-Alocação: %p\n", brk_antes);

    int chaves_parte_3[1000];
    for (int i = 0; i < 1000; i++) {
        chaves_parte_3[i] = i + 1000;
    }

    // 2. Embaralhar esse novo array
    shuffle(chaves_parte_3, 1000);

    // preenche a bst com números aleatórios
    for(int i = 0; i < 1000; i++){
        key = chaves_parte_3[i];
        sprintf(data, "dado-%d", i);
        tree_insert(t2, key, data);
    }

    brk_depois = setup_brk();
    printf("BRK DEPOIS da Re-Alocação: %p\n", brk_depois);
    if (brk_depois == brk_antes) {
        printf("SUCESSO: O BRK não mudou.\n");
    } else {
        printf("AVISO: O BRK mudou (de %p para %p). Normal por usarmos o worst-fit.\n", brk_antes, brk_depois);
    }
    printf("Tamanho da Free List: %lu (Deve ser baixo)\n", LIST_SIZE);
    printf("Parte 3 concluída \n\n");


    printf("Parte 4: Liberação total da bst\n");
    brk_antes = setup_brk();
    printf("BRK ANTES da Liberação: %p\n", brk_antes);

    free_tree(t2->root);
    memory_free(t2);

    brk_depois = setup_brk();

    printf("BRK DEPOIS da Liberação: %p\n", brk_depois);
    if (brk_depois < brk_antes) {
        printf("SUCESSO: Heap encolheu (contract_brk funcionou)\n");
    } else {
        printf("FALHA: Heap NÃO encolheu!\n");
    }
    printf("Tamanho da Free List: %lu (Esperado: 0)\n", LIST_SIZE);
    printf("Parte 4 Concluída.\n\n");


    printf("Parte 5: Teste para verificar se a bst ainda está funcional\n");
    void* ptr_final = memory_alloc(10);
    printf("Alocação final em: %p\n", ptr_final);
    if (ptr_final != NULL) {
        printf("SUCESSO: Heap ainda está funcional.\n");
    } else {
        printf("FALHA: Heap não está funcional.\n");
    }
    
    return 0;
}