struct table {
    int count;
    int entries[SIZE];
};
void add(struct table *table, int entry);
int sum(const struct table *table);
