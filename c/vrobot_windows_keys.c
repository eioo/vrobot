#include "vrobot_windows_keys.h"

#include <windows.h>

/*
 * Keep the INPUT structure in C so its layout always matches the Windows ABI,
 * including the pointer-sized dwExtraInfo field on 64-bit builds.
 */
int vrobot_windows_key(unsigned short vk, unsigned short scan, unsigned int flags)
{
    INPUT input;
    ZeroMemory(&input, sizeof(input));
    input.type = INPUT_KEYBOARD;
    input.ki.wVk = vk;
    input.ki.wScan = scan;
    input.ki.dwFlags = flags;
    return SendInput(1, &input, sizeof(input)) == 1 ? 0 : -1;
}

int vrobot_windows_unicode(unsigned short unit, int up)
{
    INPUT input;
    ZeroMemory(&input, sizeof(input));
    input.type = INPUT_KEYBOARD;
    input.ki.wScan = unit;
    input.ki.dwFlags = KEYEVENTF_UNICODE | (up ? KEYEVENTF_KEYUP : 0);
    return SendInput(1, &input, sizeof(input)) == 1 ? 0 : -1;
}
