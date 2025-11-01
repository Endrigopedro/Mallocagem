#include <stdio.h>
#include <unistd.h> // Para sbrk

// --- Protótipos da Biblioteca Assembly ---
extern void* setup_brk();
extern void dismiss_brk();
extern unsigned long heap_start;

// Nossas funções principais da biblioteca
extern void* memory_alloc(unsigned long size);
extern void memory_free(void* ptr);

// --- Acessores para Globais Assembly (para Debug) ---
extern unsigned long list_manager[3];
#define LIST_FIRST list_manager[0]
#define LIST_END   list_manager[1]
#define LIST_SIZE  list_manager[2]


int main() {
    // 1. "Prime" o printf para ele alocar seus buffers ANTES de nós
    printf("COMEÇANDO O TRABALHO DE SB -- printf de debug\n\n");
    
    // 2. A inicialização (list_create) foi removida.
    //    O memory_alloc a seguir deve chamá-la automaticamente.
    printf("Heap start (antes da 1ª alocação): %p\n", (void*)heap_start);
    printf("----------------------------------\n\n");


    // --- Testando memory_alloc ---
    printf("--- Testando memory_alloc ---\n");
    printf("Alocando ptr1 (100 bytes)...\n");
    void* ptr1 = memory_alloc(100);
    printf("  -> ptr1 alocado em: %p\n", ptr1);
    printf("  -> Heap start (após 1ª alocação): %p\n", (void*)heap_start);

    printf("Alocando ptr2 (200 bytes)...\n");
    void* ptr2 = memory_alloc(200);
    printf("  -> ptr2 alocado em: %p\n", ptr2);
    
    printf("Alocando ptr3 (300 bytes)...\n");
    void* ptr3 = memory_alloc(300);
    printf("  -> ptr3 alocado em: %p\n", ptr3);
    
    if (ptr1 == NULL || ptr2 == NULL || ptr3 == NULL) {
        printf("FALHA: Uma alocação retornou NULL!\n");
        return 1;
    }
    printf("SUCESSO: Alocações básicas funcionaram.\n");
    printf("----------------------------------\n\n");


    // --- Testando memory_free (bloco do meio) ---
    printf("--- Testando memory_free (bloco do meio) ---\n");
    printf("Liberando ptr2 (%p)...\n", ptr2);
    memory_free(ptr2);
    printf("  -> Tamanho da Free List: %lu (Esperado: 1)\n", LIST_SIZE);
    if (LIST_SIZE == 1) printf("  SUCESSO: ptr2 foi para a free list.\n");
    else printf("  FALHA: Tamanho da lista incorreto!\n");
    printf("----------------------------------\n\n");


    // --- Testando Reutilização (find/split) ---
    printf("--- Testando Reutilização de Bloco ---\n");
    printf("Alocando ptr4 (50 bytes)...\n");
    void* ptr4 = memory_alloc(50);
    printf("  -> ptr4 alocado em: %p (Esperado: %p)\n", ptr4, ptr2);
    printf("  -> Tamanho da Free List: %lu (Esperado: 1, do split)\n", LIST_SIZE);
    
    if (ptr4 == ptr2) printf("  SUCESSO: Bloco ptr2 foi reutilizado.\n");
    else printf("  FALHA: Bloco ptr2 NÃO foi reutilizado!\n");
    printf("----------------------------------\n\n");


    // --- Testando _free_top e contract_brk ---
    printf("--- Testando Liberação do Topo (contract_brk) ---\n");
    printf("Liberando ptr3 (%p), que é o último bloco...\n", ptr3);
    void* brk_antes = setup_brk();
    memory_free(ptr3);
    void* brk_depois = setup_brk();
    printf("  -> Brk ANTES de free: %p\n", brk_antes);
    printf("  -> Brk DEPOIS de free: %p\n", brk_depois);

    if (brk_depois < brk_antes) printf("  SUCESSO: O heap foi encolhido (contract_brk)!\n");
    else printf("  FALHA: O heap NÃO foi encolhido!\n");
    printf("----------------------------------\n\n");


    // --- Testando Checagens de Segurança (Invalid Free) ---
    printf("--- Testando Checagens de Segurança do Free ---\n");
    printf(" (Esperado: Não crashar)\n\n");
    
    printf("Testando free(NULL)... ");
    memory_free(NULL);
    printf("OK.\n");

    printf("Testando Double Free (ptr1)... ");
    memory_free(ptr1); // Libera pela 1ª vez
    memory_free(ptr1); // Tenta liberar pela 2ª vez
    printf("OK.\n");
    
    printf("Testando Ponteiro da Stack (Alinhado)... ");
    // Truque: Alinha um array na stack para 16 bytes
    char stack_var_buffer[32];
    void* stack_ptr = (void*)(((unsigned long)stack_var_buffer + 15) & ~0xF);
    memory_free(stack_ptr);
    printf("OK.\n");

    printf("Testando Ponteiro Desalinhado (ptr4 + 1)... ");
    memory_free((void*)ptr4 + 1);
    printf("OK.\n");

    printf("\nSUCESSO: Todos os testes de segurança passaram sem crashar.\n");
    printf("----------------------------------\n\n");


    // --- Teste Final ---
    printf("--- Testando dismiss_brk (Teste Original) ---\n");
    dismiss_brk();
    printf("dismiss_brk() chamado. Heap resetado.\n");
    printf("Valor de heap_start: %p\n", (void*)heap_start);
    printf("Valor do brk atual: %p (deve ser igual a heap_start)\n", (void*)setup_brk());
    printf("-------------------------------------------\n");

    return 0;
}