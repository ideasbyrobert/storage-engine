#ifndef STORAGE_H
#define STORAGE_H

#include <fcntl.h>
#include <unistd.h>
#include <stdbool.h>
#include <stdint.h>

#define PAGE_SIZE 8192
#define PAGE_HEADER_SIZE 96

typedef struct __attribute__((packed))
{
    uint16_t offset;
    uint16_t length;
}
Slot;

typedef struct __attribute__((packed))
{
    uint32_t page_id;
    uint32_t lsn;
    uint16_t slot_count;
    uint16_t free_space_offset;
    uint16_t slot_array_offset;
    uint8_t  padding[PAGE_HEADER_SIZE - 14];
}
PageHeader;

typedef union
{
    struct
    {
        PageHeader header;
        uint8_t payload[PAGE_SIZE - PAGE_HEADER_SIZE];
    };
    uint8_t raw[PAGE_SIZE];
}
Page;

typedef struct __attribute__((packed))
{
    uint32_t page_id;
    uint16_t slot_num;
}
RID;

int  disk_open(const char *filepath);
bool disk_write_page(int fd, uint32_t page_id, const Page *page);
bool disk_read_page(int fd, uint32_t page_id, Page *page);
void disk_close(int fd);

void page_init(Page *page, uint32_t page_id);
bool page_insert_record(Page *page, const void *data, uint16_t length, RID *out_rid);
const char *page_get_record(const Page *page, uint16_t slot_num, uint16_t *out_length);

#endif /* STORAGE_H */
