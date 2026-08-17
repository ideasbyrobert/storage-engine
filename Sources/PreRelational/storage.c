#include <string.h>
#include "storage.h"

int disk_open(const char *filepath)
{
    return open(filepath, O_RDWR | O_CREAT | O_SYNC, 0644);
}

bool disk_write_page(int fd, uint32_t page_id, const Page *page)
{
    if (fd < 0) return false;

    off_t offset = (off_t)page_id * PAGE_SIZE;
    ssize_t bytes_written = pwrite(fd, page->raw, PAGE_SIZE, offset);

    return bytes_written == PAGE_SIZE;
}

bool disk_read_page(int fd, uint32_t page_id, Page *page)
{
    if (fd < 0) return false;

    off_t offset = (off_t)page_id * PAGE_SIZE;
    ssize_t bytes_read = pread(fd, page->raw, PAGE_SIZE, offset);

    return bytes_read == PAGE_SIZE;
}

void disk_close(int fd)
{
    if (fd >= 0) {
        close(fd);
    }
}

void page_init(Page *page, uint32_t page_id)
{
    memset(page->raw, 0, PAGE_SIZE);
    page->header.page_id = page_id;
    page->header.lsn = 0;
    page->header.slot_count = 0;
    page->header.free_space_offset = PAGE_HEADER_SIZE;
    page->header.slot_array_offset = PAGE_SIZE;
}

static uint16_t slot_offset_for(uint16_t slot_num)
{
    return (uint16_t)(PAGE_SIZE - ((uint32_t)slot_num + 1) * sizeof(Slot));
}

bool page_insert_record(Page *page, const void *data, uint16_t length, RID *out_rid)
{
    if (page == NULL || data == NULL || length == 0) return false;

    uint16_t free_start = page->header.free_space_offset;
    uint16_t slot_end   = page->header.slot_array_offset;
    if (slot_end < free_start) return false;

    uint32_t required = (uint32_t)length + sizeof(Slot);
    if (required > (uint32_t)(slot_end - free_start)) return false;

    memcpy(page->raw + free_start, data, length);

    Slot slot = { .offset = free_start, .length = length };
    uint16_t slot_pos = slot_offset_for(page->header.slot_count);
    memcpy(page->raw + slot_pos, &slot, sizeof(Slot));

    if (out_rid != NULL) {
        out_rid->page_id  = page->header.page_id;
        out_rid->slot_num = page->header.slot_count;
    }

    page->header.free_space_offset = (uint16_t)(free_start + length);
    page->header.slot_array_offset = slot_pos;
    page->header.slot_count += 1;

    return true;
}

const char *page_get_record(const Page *page, uint16_t slot_num, uint16_t *out_length)
{
    if (page == NULL || slot_num >= page->header.slot_count) return NULL;

    Slot slot;
    memcpy(&slot, page->raw + slot_offset_for(slot_num), sizeof(Slot));

    if (slot.length == 0) return NULL;
    if ((uint32_t)slot.offset + slot.length > PAGE_SIZE) return NULL;

    if (out_length != NULL) *out_length = slot.length;

    return (const char *)(page->raw + slot.offset);
}
