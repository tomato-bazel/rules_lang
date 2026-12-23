#include <stdio.h>
#include <stdlib.h>
#include "table.h"

int main(void)
{
    struct table *table = calloc(1, sizeof *table);
    for (int i = 0; i < SIZE; i++)
        add(table, i * i);
    printf("%d entries, sum %d\n", table->count, sum(table));
    free(table);
    return 0;
}
