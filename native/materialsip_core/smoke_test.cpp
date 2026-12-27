#include "materialsip_core.h"

#include <cstdio>
#include <cstring>

static void OnEvent(const char* json) {
  if (json != nullptr) {
    std::printf("[msip_event] %s\n", json);
    msip_free_string(const_cast<char*>(json));
  }
}

int main() {
  const int32_t rc = msip_init("{\"vad\":false,\"ec\":true}", OnEvent);
  if (rc != 0) {
    std::fprintf(stderr, "msip_init failed with code %d\n", rc);
    return 1;
  }

  char* devs = msip_list_audio_devices();
  if (devs == nullptr || std::strlen(devs) < 2) {
    std::fprintf(stderr, "msip_list_audio_devices returned empty\n");
    msip_shutdown();
    return 2;
  }

  std::printf("Audio devices JSON (%zu bytes): %.220s...\n",
              std::strlen(devs), devs);
  msip_free_string(devs);
  msip_shutdown();
  std::printf("materialsip_core smoke test PASSED\n");
  return 0;
}
