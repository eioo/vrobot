#ifndef VROBOT_WINDOWS_KEYS_H
#define VROBOT_WINDOWS_KEYS_H

#ifdef __cplusplus
extern "C" {
#endif

int vrobot_windows_key(unsigned short vk, unsigned short scan, unsigned int flags);
int vrobot_windows_unicode(unsigned short unit, int up);

#ifdef __cplusplus
}
#endif

#endif
