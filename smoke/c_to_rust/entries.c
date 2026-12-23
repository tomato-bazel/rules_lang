#include "table.h"

void add(struct table *table, int entry) { table->entries[table->count++] = entry; }

int sum(const struct table *table)
{
    int total = 0;
    for (const int *entry = table->entries; entry < table->entries + table->count; entry++)
        total += *entry;
    return total;
}

int unused(void) { return 1; }
