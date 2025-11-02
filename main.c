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


int teste_liberar_null();
int teste_alocar_zero();
int teste_reutilizacao_exata();
int teste_divisao_de_bloco();
int teste_coalescencia_simples();
int teste_coalescencia_avancada();
int teste_contracao_heap();
int teste_worst_fit_especifico();
int teste_integridade_dados();

// --- Protótipos dos Testes ---
int teste_alocacao_simples(){

    printf("testando a alocação simples");
    void *brk_antes = setup_brk;
    char *ptr = memory_alloc(100);
    void *brk_depois = setup_brk;
    if(ptr && brk_antes < brk_depois){
        ptr = "hello word!";
        printf("O ponteiro recebeu a seguinte mensagem: %s/n", ptr);
        if(ptr == "hello word!"){
            printf("Sucesso, ponteiro recebeu a string correta");
        }else{
            printf("Falhou, ponteiro não recebeu a string");
        }
         printf("Brk antes da alocação: %d/n", brk_antes);
        printf("Brk depois da alocação: %d/n", brk_depois);
        memory_free(ptr);
        return 1;
    }else {
        printf("Alocação falhou ou brk não aumentou");  
        printf("Brk antes da alocação: %d/n", brk_antes);
        printf("Brk depois da alocação: %d/n", brk_depois);
        return 0;
    }
}

int main() {

    printf("COMEÇANDO O TRABALHO DE SB -- printf de debug\n\n");

    if(teste_alocacao_simples()){
        printf("Teste 1 foi um sucesso");
    }else{
        printf("Teste 1 falhou")
    }
    
}