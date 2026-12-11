#include "vrobot_image.h"

#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static void test_bgra(void)
{
    const unsigned char source[] = {
        1, 2, 3, 255,
        4, 5, 6, 255,
    };
    unsigned char *rgba = NULL;
    assert(vrobot_image_to_rgba(2, 1, 8, 4, source, &rgba) == VROBOT_IMAGE_OK);
    assert(rgba[0] == 3 && rgba[1] == 2 && rgba[2] == 1 && rgba[3] == 255);
    assert(rgba[4] == 6 && rgba[5] == 5 && rgba[6] == 4 && rgba[7] == 255);
    free(rgba);
}

static void test_rgba_and_padding(void)
{
    const unsigned char source[] = {
        10, 20, 30, 40, 50, 60, 70, 80,
        11, 21, 31, 41, 51, 61, 71, 81,
    };
    unsigned char *rgba = NULL;
    assert(vrobot_image_to_rgba(1, 2, 8, 17, source, &rgba) == VROBOT_IMAGE_OK);
    assert(rgba[0] == 10 && rgba[1] == 20 && rgba[2] == 30 && rgba[3] == 255);
    assert(rgba[4] == 11 && rgba[5] == 21 && rgba[6] == 31 && rgba[7] == 255);
    free(rgba);
}

static void test_rgb888(void)
{
    const unsigned char source[] = {
        1, 2, 3,
        4, 5, 6,
    };
    unsigned char *rgba = NULL;
    assert(vrobot_image_to_rgba(2, 1, 6, 13, source, &rgba) == VROBOT_IMAGE_OK);
    assert(rgba[0] == 1 && rgba[1] == 2 && rgba[2] == 3 && rgba[3] == 255);
    assert(rgba[4] == 4 && rgba[5] == 5 && rgba[6] == 6 && rgba[7] == 255);
    free(rgba);
}

static void test_grayscale(void)
{
    const unsigned char source[] = { 9, 200 };
    unsigned char *rgba = NULL;
    assert(vrobot_image_to_rgba(2, 1, 2, 24, source, &rgba) == VROBOT_IMAGE_OK);
    assert(rgba[0] == 9 && rgba[1] == 9 && rgba[2] == 9 && rgba[3] == 255);
    assert(rgba[4] == 200 && rgba[5] == 200 && rgba[6] == 200 && rgba[7] == 255);
    free(rgba);
}

static void test_rejects_unknown_format(void)
{
    const unsigned char source[] = { 0, 0, 0, 0 };
    unsigned char *rgba = (unsigned char *)0x1;
    assert(vrobot_image_to_rgba(1, 1, 4, 7, source, &rgba) ==
           VROBOT_IMAGE_UNSUPPORTED_FORMAT);
    assert(rgba == NULL);
}

static void test_rejects_short_stride(void)
{
    const unsigned char source[] = { 0, 0, 0 };
    unsigned char *rgba = (unsigned char *)0x1;
    assert(vrobot_image_to_rgba(2, 1, 4, 13, source, &rgba) ==
           VROBOT_IMAGE_INVALID_STRIDE);
    assert(rgba == NULL);
}

static void test_rejects_invalid_size(void)
{
    const unsigned char source[] = { 0, 0, 0, 0 };
    unsigned char *rgba = (unsigned char *)0x1;
    assert(vrobot_image_to_rgba(0, 1, 4, 4, source, &rgba) ==
           VROBOT_IMAGE_INVALID_SIZE);
    assert(rgba == NULL);
}

int main(void)
{
    test_bgra();
    test_rgba_and_padding();
    test_rgb888();
    test_grayscale();
    test_rejects_unknown_format();
    test_rejects_short_stride();
    test_rejects_invalid_size();
    puts("image tests ok");
    return 0;
}
