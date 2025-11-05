#ifndef BST_H
#define BST_H

struct node_t  {
    int key;
    char* data;
    struct node_t *left;
    struct node_t *right;
    struct node_t *parent;
};

struct tree_t{
    struct node_t *root;
};

struct tree_t *tree_create();

struct node_t *node_create(char *data, int key);

struct node_t *node_search (struct node_t *n, int key);

struct node_t *tree_max(struct node_t *x);

void print_tree (struct node_t *root, int h);

void tree_insert(struct tree_t *t, int key, char* data);

void tree_delete(struct tree_t *t, int key);

void free_tree(struct node_t *n);

void tree_print_in_order(struct node_t *n);


#endif