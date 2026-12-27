#ifndef MATERIALSIP_CORE_H_
#define MATERIALSIP_CORE_H_

#include <stdint.h>

#ifdef _WIN32
#ifdef MATERIALSIP_CORE_EXPORTS
#define MSIP_API __declspec(dllexport)
#else
#define MSIP_API __declspec(dllimport)
#endif
#else
#define MSIP_API __attribute__((visibility("default")))
#endif

#ifdef __cplusplus
extern "C" {
#endif

// Receives heap-allocated UTF-8 JSON events. Callee must free via msip_free_string.
typedef void (*msip_event_cb)(const char* json_event);

MSIP_API int32_t msip_init(const char* config_json, msip_event_cb callback);
MSIP_API void msip_shutdown(void);
MSIP_API int32_t msip_command(const char* json_payload);
MSIP_API char* msip_list_audio_devices(void);
MSIP_API void msip_free_string(char* str);

#ifdef __cplusplus
}
#endif

#endif  // MATERIALSIP_CORE_H_
