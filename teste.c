#include <stdio.h>
#include <unistd.h> // Para sbrk

// --- Protótipos da Biblioteca Assembly ---

// Funções originais
extern void* setup_brk();
extern void dismiss_brk();
extern unsigned long heap_start;

// Novas funções da lista
extern long list_create(); // Retorna 1 (sucesso) ou -1 (falha)
extern void* nodo_create(unsigned long size); // Retorna ponteiro ou -1
extern void insert_nodo(void* block_to_insert); // MODIFICADO
extern void delete_nodo(void* block_to_delete); // MODIFICADO

// --- Acessores para Globais Assembly ---

// Em assembly: list_manager : resq 3
// Em C, acessamos como um array de 3 'unsigned long'
extern unsigned long list_manager[3];

// Nossos 'defines' em C para os offsets da 'struct' da lista
#define LIST_FIRST list_manager[0]
#define LIST_END   list_manager[1]
#define LIST_SIZE  list_manager[2]

// Em assembly: BLOCK_NEXT_POINTER equ 8
// Função auxiliar em C para ler o ponteiro 'next' de um bloco
unsigned long get_next_ptr(void* block) {
    if (block == NULL) {
        return 0; // Ou algum valor de erro
    }
    // Cast para um array de 'unsigned long' (8 bytes cada)
    // O ponteiro 'next' está no índice 1 (offset 8)
    return ((unsigned long*)block)[1];
}


int main() {

    // --- Início do Teste Original (IMPORTANTE!) ---
    // Este printf "prime" o heap do stdio.
    // Ele força o printf a alocar seus buffers internos ANTES
    // de chamarmos nosso setup_brk(). Se não fizermos isso,
    // o printf pode chamar sbrk() depois e bagunçar nosso 'heap_start'.
    printf("COMEÇANDO O TRABALHO DE SB -- printf de debug\n\n");

    printf("--- Testando setup_brk (Teste Original) ---\n");
    printf("setup_brk: %p\n", (void*)setup_brk());
    printf("valor de heap_start: %p\n", (void*)heap_start);
    printf("setup_brk (deve ser o mesmo): %p \n", (void*)setup_brk());
    printf("-------------------------------------------\n\n");


    // --- INÍCIO DOS TESTES DA LISTA ---
    printf("--- Testando Funções da Lista Encadeada ---\n");

    // 1. Teste: list_create()
    printf("1. Chamando list_create()...\n");
    if (list_create() == -1) {
        printf("   ERRO: list_create() falhou! (setup_brk falhou?)\n");
        return 1;
    }
    printf("   list_create() OK.\n");
    printf("   Estado inicial: FIRST=0x%lx, END=0x%lx, SIZE=%lu\n",
           LIST_FIRST, LIST_END, LIST_SIZE);

    if (LIST_FIRST != 0 || LIST_END != 0 || LIST_SIZE != 0) {
        printf("   FALHA: Lista não está vazia após create!\n");
    } else {
        printf("   SUCESSO: Lista está corretamente vazia.\n");
    }

    // 2. Teste: Simular alocação de blocos (com nodo_create)
    printf("\n2. Criando 3 blocos de teste com nodo_create()...\n");
    // Usamos nodo_create para pegar ponteiros de memória válidos e contíguos
    void* block1 = nodo_create(64);
    void* block2 = nodo_create(64);
    void* block3 = nodo_create(64);

    if (block1 == (void*)-1 || block2 == (void*)-1 || block3 == (void*)-1) {
        printf("ERRO: nodo_create() falhou!\n");
        return 1;
    }
    
    // Nossos testes dependem que block1 < block2 < block3
    printf("   Endereços dos blocos (A, B, C): %p, %p, %p\n", block1, block2, block3);
    if (!(block1 < block2 && block2 < block3)) {
        printf("   AVISO: Endereços dos blocos não são contíguos/ordenados! Teste pode falhar.\n");
    }


    // 3. Teste: insert()
    //    Vamos inserir fora de ordem (B, C, A) para testar a lógica de ordenação.
    printf("\n3. Testando insert_nodo() (inserindo B, C, A)...\n"); // MODIFICADO
    insert_nodo(block2); // Insere B // MODIFICADO
    printf("   Inseriu B (0x%p). Estado: FIRST=0x%lx, END=0x%lx, SIZE=%lu\n",
           block2, LIST_FIRST, LIST_END, LIST_SIZE);
    insert_nodo(block3); // Insere C // MODIFICADO
    printf("   Inseriu C (0x%p). Estado: FIRST=0x%lx, END=0x%lx, SIZE=%lu\n",
           block3, LIST_FIRST, LIST_END, LIST_SIZE);
    insert_nodo(block1); // Insere A (na cabeça) // MODIFICADO
    printf("   Inseriu A (0x%p). Estado: FIRST=0x%lx, END=0x%lx, SIZE=%lu\n",
           block1, LIST_FIRST, LIST_END, LIST_SIZE);

    // Verificação do insert
    if (LIST_SIZE == 3 && (void*)LIST_FIRST == block1 && (void*)LIST_END == block3) {
        printf("   SUCESSO: Size=3, First=A, End=C. Ordenação correta.\n");
    } else {
        printf("   FALHA: Estado da lista incorreto!\n");
        printf("          Esperado: Size=3, First=%p, End=%p\n", block1, block3);
    }
    
    printf("   Verificando ponteiros: A->B, B->C, C->NULL\n");
    unsigned long next_a = get_next_ptr(block1);
    unsigned long next_b = get_next_ptr(block2);
    unsigned long next_c = get_next_ptr(block3);
    printf("   [A].next = 0x%lx (Esperado: 0x%p)\n", next_a, block2);
    printf("   [B].next = 0x%lx (Esperado: 0x%p)\n", next_b, block3);
    printf("   [C].next = 0x%lx (Esperado: 0x0)\n", next_c);

    if (next_a != (unsigned long)block2 || next_b != (unsigned long)block3 || next_c != 0) {
        printf("   FALHA: Ponteiros da lista estão incorretos!\n");
    }

    // 4. Teste: delete() (removendo do meio)
    printf("\n4. Testando delete_nodo() (removendo Bloco B, do meio)...\n"); // MODIFICADO
    delete_nodo(block2); // MODIFICADO
    printf("   Deletou B. Estado: FIRST=0x%lx, END=0x%lx, SIZE=%lu\n",
           LIST_FIRST, LIST_END, LIST_SIZE);

    next_a = get_next_ptr(block1);
    printf("   Verificando [A].next = 0x%lx (Esperado: 0x%p)\n", next_a, block3);
    
    if (LIST_SIZE == 2 && (void*)LIST_FIRST == block1 && (void*)LIST_END == block3 && next_a == (unsigned long)block3) {
        printf("   SUCESSO: Bloco B removido, A->C.\n");
    } else {
        printf("   FALHA: Estado incorreto após deletar o B.\n");
    }

    // 5. Teste: delete() (removendo do fim)
    printf("\n5. Testando delete_nodo() (removendo Bloco C, do fim)...\n"); // MODIFICADO
    delete_nodo(block3); // MODIFICADO
    printf("   Deletou C. Estado: FIRST=0x%lx, END=0x%lx, SIZE=%lu\n",
           LIST_FIRST, LIST_END, LIST_SIZE);
    
    next_a = get_next_ptr(block1);
    printf("   Verificando [A].next = 0x%lx (Esperado: 0x0)\n", next_a);

    if (LIST_SIZE == 1 && (void*)LIST_FIRST == block1 && (void*)LIST_END == block1 && next_a == 0) {
        printf("   SUCESSO: Bloco C removido, A->NULL. 'End' atualizado.\n");
    } else {
        printf("   FALHA: Estado incorreto após deletar o C.\n");
    }
    
    // 6. Teste: delete() (removendo da cabeça)
    printf("\n6. Testando delete_nodo() (removendo Bloco A, da cabeça)...\n"); // MODIFICADO
    delete_nodo(block1); // MODIFICADO
    printf("   Deletou A. Estado: FIRST=0x%lx, END=0x%lx, SIZE=%lu\n",
           LIST_FIRST, LIST_END, LIST_SIZE);

    if (LIST_SIZE == 0 && LIST_FIRST == 0 && LIST_END == 0) {
        printf("   SUCESSO: Lista está vazia novamente.\n");
    } else {
        printf("   FALHA: Lista não está vazia!\n");
    }
    
    // 7. Teste: delete() (nó não existente)
    printf("\n7. Testando delete_nodo() (removendo Bloco B novamente)...\n"); // MODIFICADO
    printf("   (Esperado: não crashar e não fazer nada)\n");
    delete_nodo(block2); // MODIFICADO
    printf("   Deletou B (não existente). Estado: FIRST=0x%lx, END=0x%lx, SIZE=%lu\n",
           LIST_FIRST, LIST_END, LIST_SIZE);
    if (LIST_SIZE == 0) {
        printf("   SUCESSO: Tamanho da lista permaneceu 0.\n");
    } else {
        printf("   FALHA: Tamanho da lista mudou indevidamente!\n");
    }
    printf("-------------------------------------------\n\n");
    
    
    // --- Teste Final (do main original) ---
    printf("--- Testando dismiss_brk (Teste Original) ---\n");
    printf("dismiss_brk()\n");
    dismiss_brk(); // Reseta o heap para o começo
    printf("valor de heap_start (após dismiss): %p\n", (void*)heap_start);
    printf("setup_brk (após dismiss): %p \n", (void*)setup_brk());
    printf("-------------------------------------------\n");


    return 0;
}