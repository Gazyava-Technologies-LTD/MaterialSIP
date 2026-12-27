#include "materialsip_core.h"

#include <cstdio>
#include <cstring>

static int g_call_events = 0;

static void OnEvent(const char* json) {
  if (json != nullptr) {
    if (std::strstr(json, "\"type\":\"call_state\"") != nullptr) {
      ++g_call_events;
    }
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

  // Regression test: register TLS+SRTP account and initiate an outgoing call
  // without deadlocking on recursive PJSIP callbacks (previously 0xc0000409).
  const int32_t reg_rc = msip_command(
      "{\"action\":\"register_account\",\"server\":\"127.0.0.1:15501\","
      "\"domain\":\"127.0.0.1:15501\",\"username\":\"2705\","
      "\"authId\":\"2705\",\"password\":\"test\",\"transport\":\"tls\","
      "\"srtp\":\"mandatory\"}");
  if (reg_rc != 0) {
    std::fprintf(stderr, "register_account failed with code %d\n", reg_rc);
    msip_shutdown();
    return 3;
  }

  const int32_t call_rc =
      msip_command("{\"action\":\"make_call\",\"destination\":\"601\"}");
  if (call_rc != 0) {
    std::fprintf(stderr, "make_call failed with code %d\n", call_rc);
    msip_shutdown();
    return 4;
  }

  msip_command("{\"action\":\"hangup_all\"}");
  msip_shutdown();

  if (g_call_events == 0) {
    std::fprintf(stderr, "Expected at least one call_state event\n");
    return 5;
  }

  std::printf("materialsip_core smoke test PASSED (%d call events)\n",
              g_call_events);
  return 0;
}
