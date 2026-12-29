#ifndef MATERIALSIP_CORE_EXPORTS
#define MATERIALSIP_CORE_EXPORTS
#endif
#include "materialsip_core.h"

#include <pjsua-lib/pjsua.h>
#include <pjsua2.hpp>

#ifdef __ANDROID__
#include <android/log.h>
#include <jni.h>
#endif

#include <algorithm>
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <locale>
#include <map>
#include <memory>
#include <mutex>
#include <sstream>
#include <string>
#include <thread>
#include <vector>

namespace {

// --- Minimal self-contained JSON helpers (zero external header deps) ---

std::string JsonEscape(const std::string& s) {
  std::string out;
  out.reserve(s.size() + 8);
  for (unsigned char c : s) {
    switch (c) {
      case '"':
        out += "\\\"";
        break;
      case '\\':
        out += "\\\\";
        break;
      case '\b':
        out += "\\b";
        break;
      case '\f':
        out += "\\f";
        break;
      case '\n':
        out += "\\n";
        break;
      case '\r':
        out += "\\r";
        break;
      case '\t':
        out += "\\t";
        break;
      default:
        if (c < 0x20) {
          char buf[8];
          snprintf(buf, sizeof(buf), "\\u%04x", c);
          out += buf;
        } else {
          out.push_back(static_cast<char>(c));
        }
        break;
    }
  }
  return out;
}

bool FindJsonKeyPos(const std::string& json, const std::string& key,
                    size_t& value_pos) {
  const std::string needle = "\"" + key + "\"";
  size_t pos = 0;
  while ((pos = json.find(needle, pos)) != std::string::npos) {
    size_t colon = json.find_first_not_of(" \t\r\n", pos + needle.size());
    if (colon != std::string::npos && json[colon] == ':') {
      size_t val = json.find_first_not_of(" \t\r\n", colon + 1);
      if (val != std::string::npos) {
        value_pos = val;
        return true;
      }
    }
    pos += needle.size();
  }
  return false;
}

std::string JsonGetString(const std::string& json, const std::string& key,
                          const std::string& fallback = "") {
  size_t pos = 0;
  if (!FindJsonKeyPos(json, key, pos) || json[pos] != '"') {
    return fallback;
  }
  ++pos;
  std::string result;
  while (pos < json.size()) {
    char c = json[pos++];
    if (c == '"') {
      return result;
    }
    if (c == '\\' && pos < json.size()) {
      char esc = json[pos++];
      switch (esc) {
        case '"':
        case '\\':
        case '/':
          result.push_back(esc);
          break;
        case 'n':
          result.push_back('\n');
          break;
        case 'r':
          result.push_back('\r');
          break;
        case 't':
          result.push_back('\t');
          break;
        default:
          result.push_back(esc);
          break;
      }
    } else {
      result.push_back(c);
    }
  }
  return fallback;
}

bool JsonGetBool(const std::string& json, const std::string& key,
                 bool fallback) {
  size_t pos = 0;
  if (!FindJsonKeyPos(json, key, pos)) {
    return fallback;
  }
  if (json.compare(pos, 4, "true") == 0) return true;
  if (json.compare(pos, 5, "false") == 0) return false;
  return fallback;
}

int JsonGetInt(const std::string& json, const std::string& key, int fallback) {
  size_t pos = 0;
  if (!FindJsonKeyPos(json, key, pos)) {
    return fallback;
  }
  char* end = nullptr;
  long val = std::strtol(json.c_str() + pos, &end, 10);
  if (end == json.c_str() + pos) {
    return fallback;
  }
  return static_cast<int>(val);
}

double JsonGetDouble(const std::string& json, const std::string& key,
                     double fallback) {
  size_t pos = 0;
  if (!FindJsonKeyPos(json, key, pos)) {
    return fallback;
  }
  char* end = nullptr;
  double val = std::strtod(json.c_str() + pos, &end);
  if (end == json.c_str() + pos) {
    return fallback;
  }
  return val;
}

std::vector<std::string> JsonGetStringArray(const std::string& json,
                                            const std::string& key) {
  std::vector<std::string> out;
  size_t pos = 0;
  if (!FindJsonKeyPos(json, key, pos) || json[pos] != '[') {
    return out;
  }
  ++pos;
  while (pos < json.size()) {
    pos = json.find_first_not_of(" \t\r\n,", pos);
    if (pos == std::string::npos || json[pos] == ']') {
      break;
    }
    if (json[pos] == '"') {
      ++pos;
      std::string item;
      while (pos < json.size() && json[pos] != '"') {
        if (json[pos] == '\\' && pos + 1 < json.size()) {
          ++pos;
        }
        item.push_back(json[pos++]);
      }
      if (pos < json.size() && json[pos] == '"') {
        ++pos;
      }
      out.push_back(item);
    } else {
      break;
    }
  }
  return out;
}

char* AllocHeapString(const std::string& s) {
  char* buf = static_cast<char*>(std::malloc(s.size() + 1));
  if (buf != nullptr) {
    std::memcpy(buf, s.data(), s.size());
    buf[s.size()] = '\0';
  }
  return buf;
}

std::string ParseSipDisplayName(const std::string& uri) {
  const size_t q1 = uri.find('"');
  if (q1 != std::string::npos) {
    const size_t q2 = uri.find('"', q1 + 1);
    if (q2 != std::string::npos && q2 > q1 + 1) {
      return uri.substr(q1 + 1, q2 - q1 - 1);
    }
  }
  return "";
}

std::string ParseSipNumber(const std::string& uri) {
  const size_t sip = uri.find("sip:");
  const size_t start = (sip != std::string::npos) ? sip + 4 : 0;
  size_t end = uri.find('@', start);
  if (end == std::string::npos) {
    end = uri.find('>', start);
  }
  if (end == std::string::npos) {
    end = uri.size();
  }
  if (end > start) {
    return uri.substr(start, end - start);
  }
  return uri;
}

// --- Core Engine State ---

class SipCall;
class SipAccountImpl;

#ifdef __ANDROID__
class AndroidLogWriter : public pj::LogWriter {
 public:
  void write(const pj::LogEntry& entry) override {
    int prio = ANDROID_LOG_DEBUG;
    if (entry.level <= 1) {
      prio = ANDROID_LOG_ERROR;
    } else if (entry.level == 2) {
      prio = ANDROID_LOG_WARN;
    } else if (entry.level == 3) {
      prio = ANDROID_LOG_INFO;
    }
    __android_log_print(prio, "MaterialSIP", "%s", entry.msg.c_str());
  }
};
#endif

struct EngineState {
  std::recursive_mutex mutex;
  std::mutex callback_mutex;
  msip_event_cb callback = nullptr;
#ifdef __ANDROID__
  std::unique_ptr<AndroidLogWriter> android_log_writer;
#endif
  std::unique_ptr<pj::Endpoint> endpoint;
  std::unique_ptr<SipAccountImpl> account;
  std::map<int, std::shared_ptr<SipCall>> calls;
  pj::TransportId udp_transport = PJSUA_INVALID_ID;
  pj::TransportId tcp_transport = PJSUA_INVALID_ID;
  pj::TransportId tls_transport = PJSUA_INVALID_ID;
  std::string current_domain;
  std::string current_transport_param;
  float speaker_volume = 0.85f;
  float mic_volume = 0.85f;
  bool mic_boost = false;
  bool initialized = false;
  std::atomic<bool> meter_running{false};
  std::thread meter_thread;

  void SetCallback(msip_event_cb cb) {
    std::lock_guard<std::mutex> lock(callback_mutex);
    callback = cb;
  }

  void EmitJson(const std::string& json) {
    msip_event_cb cb = nullptr;
    {
      std::lock_guard<std::mutex> lock(callback_mutex);
      cb = callback;
    }
    if (cb != nullptr) {
      cb(AllocHeapString(json));
    }
  }

  void EmitError(const std::string& msg) {
    EmitJson("{\"type\":\"error\",\"message\":\"" + JsonEscape(msg) + "\"}");
  }
};

EngineState g_engine;

void RebuildConferenceMeshLocked();
void PruneDisconnectedCallsLocked();

class SipCall : public pj::Call {
 public:
  SipCall(pj::Account& acc, int call_id, const std::string& direction)
      : pj::Call(acc, call_id), direction_(direction) {}

  ~SipCall() override { StopRecordingInternal(); }

  std::string direction_;
  bool is_muted_ = false;
  bool is_held_ = false;
  bool is_in_conference_ = false;
  bool is_recording_ = false;
  bool is_disconnected_ = false;
  std::string recording_path_;
  std::unique_ptr<pj::AudioMediaRecorder> recorder_;

  void EmitCallSnapshot(const pj::CallInfo& ci, const std::string& forced_state = "") {
    std::string state = forced_state;
    if (state.empty()) {
      switch (ci.state) {
        case PJSIP_INV_STATE_INCOMING:
          state = "incoming";
          break;
        case PJSIP_INV_STATE_CALLING:
          state = "dialing";
          break;
        case PJSIP_INV_STATE_EARLY:
          state = "ringing";
          break;
        case PJSIP_INV_STATE_CONNECTING:
          state = "connecting";
          break;
        case PJSIP_INV_STATE_CONFIRMED:
          state = is_held_ ? "held" : "active";
          break;
        case PJSIP_INV_STATE_DISCONNECTED:
          state = (ci.lastStatusCode >= 400 && ci.connectDuration.sec == 0)
                      ? "failed"
                      : "ended";
          break;
        default:
          state = "ended";
          break;
      }
    }

    std::string codec_label = "audio";
    for (unsigned i = 0; i < ci.media.size(); ++i) {
      if (ci.media[i].type == PJMEDIA_TYPE_AUDIO &&
          ci.media[i].status != PJSUA_CALL_MEDIA_NONE) {
        try {
          pj::StreamInfo si = getStreamInfo(i);
          if (!si.codecName.empty()) {
            codec_label = si.codecName;
            if (si.codecClockRate > 0) {
              codec_label += "/" + std::to_string(si.codecClockRate);
            }
          }
        } catch (...) {
        }
        break;
      }
    }

    const std::string remote_num = ParseSipNumber(ci.remoteUri);
    const std::string remote_name = ParseSipDisplayName(ci.remoteUri);
    std::ostringstream oss;
    oss.imbue(std::locale::classic());
    oss << "{\"type\":\"call_state\""
        << ",\"callId\":\"" << ci.id << "\""
        << ",\"state\":\"" << state << "\""
        << ",\"direction\":\"" << direction_ << "\""
        << ",\"remoteNumber\":\"" << JsonEscape(remote_num) << "\""
        << ",\"remoteName\":\"" << JsonEscape(remote_name) << "\""
        << ",\"code\":" << ci.lastStatusCode
        << ",\"reason\":\"" << JsonEscape(ci.lastReason) << "\""
        << ",\"isMuted\":" << (is_muted_ ? "true" : "false")
        << ",\"isHeld\":" << (is_held_ ? "true" : "false")
        << ",\"isInConference\":" << (is_in_conference_ ? "true" : "false")
        << ",\"isRecording\":" << (is_recording_ ? "true" : "false")
        << ",\"recordingPath\":\"" << JsonEscape(recording_path_) << "\""
        << ",\"codec\":\"" << JsonEscape(codec_label) << "\""
        << "}";
    g_engine.EmitJson(oss.str());
  }

  void ApplyAudioRouting() {
    try {
      pj::CallInfo ci = getInfo();
      pj::AudDevManager& adm = pj::Endpoint::instance().audDevManager();

      pj::AudioMedia* play = nullptr;
      pj::AudioMedia* cap = nullptr;
      try {
        play = &adm.getPlaybackDevMedia();
      } catch (const pj::Error& e) {
        g_engine.EmitError("Playback audio device error: " + e.info());
      }
      try {
        cap = &adm.getCaptureDevMedia();
      } catch (const pj::Error& e) {
        g_engine.EmitError("Capture audio device error: " + e.info());
      }

      for (unsigned i = 0; i < ci.media.size(); ++i) {
        if (ci.media[i].type == PJMEDIA_TYPE_AUDIO &&
            (ci.media[i].status == PJSUA_CALL_MEDIA_ACTIVE ||
             ci.media[i].status == PJSUA_CALL_MEDIA_REMOTE_HOLD)) {
          pj::AudioMedia call_med = getAudioMedia(static_cast<int>(i));
          // In pjsua2, adjustTxLevel scales audio FROM this call port INTO the
          // conference bridge (remote voice -> speaker), while adjustRxLevel
          // scales audio FROM the bridge INTO this call port (local mic -> remote).
          call_med.adjustTxLevel(g_engine.speaker_volume * 1.25f);
          call_med.adjustRxLevel(g_engine.mic_volume *
                                 (g_engine.mic_boost ? 1.8f : 1.15f));
          if (play != nullptr) {
            call_med.startTransmit(*play);
          }
          if (cap != nullptr) {
            if (is_muted_) {
              try {
                cap->stopTransmit(call_med);
              } catch (...) {
              }
            } else {
              cap->startTransmit(call_med);
            }
          }
          if (is_recording_ && recorder_) {
            call_med.startTransmit(*recorder_);
            if (cap != nullptr && !is_muted_) {
              cap->startTransmit(*recorder_);
            }
          }
        }
      }
    } catch (const pj::Error& e) {
      g_engine.EmitError("Audio routing error: " + e.info());
    } catch (...) {
    }
  }

  bool StartRecordingInternal(const std::string& path) {
    try {
      StopRecordingInternal();
      recorder_ = std::make_unique<pj::AudioMediaRecorder>();
      recorder_->createRecorder(path);
      is_recording_ = true;
      recording_path_ = path;
      ApplyAudioRouting();
      return true;
    } catch (const pj::Error& e) {
      recorder_.reset();
      is_recording_ = false;
      recording_path_.clear();
      g_engine.EmitError("Recording failed: " + e.info());
      return false;
    }
  }

  void StopRecordingInternal() {
    if (recorder_) {
      try {
        pj::AudDevManager& adm = pj::Endpoint::instance().audDevManager();
        adm.getCaptureDevMedia().stopTransmit(*recorder_);
      } catch (...) {
      }
      recorder_.reset();
    }
    is_recording_ = false;
  }

  void onCallState(pj::OnCallStateParam&) override {
    try {
      pj::CallInfo ci = getInfo();
      if (ci.state == PJSIP_INV_STATE_DISCONNECTED) {
        is_disconnected_ = true;
        StopRecordingInternal();
      }
      EmitCallSnapshot(ci);
    } catch (...) {
    }
  }

  void onCallMediaState(pj::OnCallMediaStateParam&) override {
    try {
      pj::CallInfo ci = getInfo();
      bool held = false;
      for (const auto& m : ci.media) {
        if (m.type == PJMEDIA_TYPE_AUDIO &&
            m.status == PJSUA_CALL_MEDIA_LOCAL_HOLD) {
          held = true;
        }
      }
      is_held_ = held;
      ApplyAudioRouting();
      {
        std::lock_guard<std::recursive_mutex> lock(g_engine.mutex);
        RebuildConferenceMeshLocked();
      }
      EmitCallSnapshot(ci);
    } catch (...) {
    }
  }
};

void PruneDisconnectedCallsLocked() {
  for (auto it = g_engine.calls.begin(); it != g_engine.calls.end();) {
    if (!it->second || it->second->is_disconnected_) {
      it = g_engine.calls.erase(it);
    } else {
      ++it;
    }
  }
}

void RebuildConferenceMeshLocked() {
  std::vector<SipCall*> conf_calls;
  for (auto& kv : g_engine.calls) {
    if (kv.second && !kv.second->is_disconnected_ &&
        kv.second->is_in_conference_ && !kv.second->is_held_) {
      conf_calls.push_back(kv.second.get());
    }
  }
  if (conf_calls.size() < 2) {
    return;
  }
  for (size_t i = 0; i < conf_calls.size(); ++i) {
    for (size_t j = 0; j < conf_calls.size(); ++j) {
      if (i == j) continue;
      try {
        pj::AudioMedia med_a = conf_calls[i]->getAudioMedia(-1);
        pj::AudioMedia med_b = conf_calls[j]->getAudioMedia(-1);
        med_a.startTransmit(med_b);
      } catch (...) {
      }
    }
  }
}

class SipAccountImpl : public pj::Account {
 public:
  void onRegState(pj::OnRegStateParam& prm) override {
    std::string status = "offline";
    if (prm.code >= 200 && prm.code < 300) {
      status = prm.expiration > 0 ? "registered" : "offline";
    } else if (prm.code >= 300) {
      status = "error";
    }
    std::ostringstream oss;
    oss << "{\"type\":\"registration\""
        << ",\"status\":\"" << status << "\""
        << ",\"code\":" << prm.code
        << ",\"reason\":\"" << JsonEscape(prm.reason) << "\""
        << "}";
    g_engine.EmitJson(oss.str());
  }

  void onIncomingCall(pj::OnIncomingCallParam& prm) override {
    auto call = std::make_shared<SipCall>(*this, prm.callId, "incoming");
    pj::CallOpParam ring_prm;
    ring_prm.statusCode = PJSIP_SC_RINGING;
    try {
      call->answer(ring_prm);
    } catch (...) {
    }
    pj::CallInfo ci = call->getInfo();
    call->EmitCallSnapshot(ci, "incoming");
    std::lock_guard<std::recursive_mutex> lock(g_engine.mutex);
    PruneDisconnectedCallsLocked();
    g_engine.calls[prm.callId] = std::move(call);
  }
};

void ApplyCodecPriorities(const std::vector<std::string>& enabled) {
  if (!g_engine.endpoint || enabled.empty()) {
    return;
  }
  try {
    const pj::CodecInfoVector2 codecs = g_engine.endpoint->codecEnum2();
    for (const auto& codec : codecs) {
      pj_uint8_t prio = PJMEDIA_CODEC_PRIO_DISABLED;
      for (size_t i = 0; i < enabled.size(); ++i) {
        if (codec.codecId.find(enabled[i]) != std::string::npos ||
            enabled[i].find(codec.codecId) != std::string::npos) {
          prio = static_cast<pj_uint8_t>(
              std::max<int>(PJMEDIA_CODEC_PRIO_NORMAL, 200 - static_cast<int>(i) * 10));
          break;
        }
      }
      g_engine.endpoint->codecSetPriority(codec.codecId, prio);
    }
  } catch (...) {
  }
}

#ifdef _WIN32
int FindWasapiDefaultDevId(pj::AudDevManager& adm) {
  try {
    const pj::AudioDevInfoVector2 devs = adm.enumDev2();
    for (const auto& d : devs) {
      if (d.driver == "WASAPI" && d.name.find("Wave mapper") != std::string::npos) {
        return d.id;
      }
    }
  } catch (...) {
  }
  return -1;
}

void ApplyDefaultPlatformAudio(pj::AudDevManager& adm) {
  const int wasapi_def = FindWasapiDefaultDevId(adm);
  if (wasapi_def >= 0) {
    try {
      adm.setCaptureDev(wasapi_def);
    } catch (...) {
    }
    try {
      adm.setPlaybackDev(wasapi_def);
    } catch (...) {
    }
  }
}
#else
void ApplyDefaultPlatformAudio(pj::AudDevManager&) {
  // On Linux, PJSIP uses the system default ALSA/PulseAudio/PipeWire device.
}
#endif

void EnsurePjThreadRegistered() {
  if (g_engine.endpoint && !g_engine.endpoint->libIsThreadRegistered()) {
    g_engine.endpoint->libRegisterThread("materialsip_dart");
  }
}

void StartAudioMeterThread() {
  if (g_engine.meter_running.exchange(true)) {
    return;
  }
  g_engine.meter_thread = std::thread([]() {
    bool was_active = false;
    while (g_engine.meter_running.load()) {
      // Poll at 60 ms only while a call is live; sleep longer when idle to save CPU/RAM.
      std::this_thread::sleep_for(
          std::chrono::milliseconds(was_active ? 60 : 400));
      if (!g_engine.meter_running.load()) {
        break;
      }

      bool has_active = false;
      bool emit_sample = false;
      double out_norm = 0.0;
      double in_norm = 0.0;
      {
        std::lock_guard<std::recursive_mutex> lock(g_engine.mutex);
        if (!g_engine.initialized || !g_engine.endpoint) {
          continue;
        }
        for (const auto& kv : g_engine.calls) {
          if (kv.second && !kv.second->is_disconnected_) {
            has_active = true;
            break;
          }
        }
        if (has_active) {
          if (!g_engine.endpoint->libIsThreadRegistered()) {
            try {
              g_engine.endpoint->libRegisterThread("materialsip_meter");
            } catch (...) {
            }
          }
          unsigned tx_lvl = 0;  // bridge -> sound device (speaker output)
          unsigned rx_lvl = 0;  // sound device -> bridge (mic input)
          if (pjsua_conf_get_signal_level(0, &tx_lvl, &rx_lvl) == PJ_SUCCESS) {
            out_norm = std::min(1.0, static_cast<double>(tx_lvl) / 140.0);
            in_norm = std::min(1.0, static_cast<double>(rx_lvl) / 140.0);
            emit_sample = true;
          }
        }
      }

      if (emit_sample) {
        std::ostringstream oss;
        oss.imbue(std::locale::classic());
        oss << "{\"type\":\"audio_levels\",\"input\":" << in_norm
            << ",\"output\":" << out_norm << "}";
        g_engine.EmitJson(oss.str());
      } else if (was_active && !has_active) {
        g_engine.EmitJson(
            "{\"type\":\"audio_levels\",\"input\":0.0,\"output\":0.0}");
      }
      was_active = has_active;
    }
  });
}

void StopAudioMeterThread() {
  g_engine.meter_running.store(false);
  if (g_engine.meter_thread.joinable()) {
    g_engine.meter_thread.join();
  }
}

}  // namespace

extern "C" {

MSIP_API int32_t msip_init(const char* config_json, msip_event_cb callback) {
  std::lock_guard<std::recursive_mutex> lock(g_engine.mutex);
  if (g_engine.initialized) {
    g_engine.SetCallback(callback);
    return 0;
  }

  const std::string cfg = config_json ? std::string(config_json) : "{}";
  g_engine.SetCallback(callback);
  g_engine.speaker_volume =
      static_cast<float>(JsonGetDouble(cfg, "speakerVolume", 0.85));
  g_engine.mic_volume =
      static_cast<float>(JsonGetDouble(cfg, "micVolume", 0.85));

  try {
    g_engine.endpoint = std::make_unique<pj::Endpoint>();
    g_engine.endpoint->libCreate();

    pj::EpConfig ep_cfg;
    ep_cfg.logConfig.level = 3;
    ep_cfg.logConfig.consoleLevel = 2;
#ifdef _WIN32
    if (const char* tmp = std::getenv("TEMP"); tmp != nullptr && tmp[0] != '\0') {
      ep_cfg.logConfig.filename = std::string(tmp) + "\\materialsip_pjsip.log";
    }
#elif defined(__ANDROID__)
    g_engine.android_log_writer = std::make_unique<AndroidLogWriter>();
    ep_cfg.logConfig.writer = g_engine.android_log_writer.get();
    ep_cfg.logConfig.level = 4;
    ep_cfg.logConfig.consoleLevel = 0;
#else
    const char* log_dir = std::getenv("XDG_RUNTIME_DIR");
    if (log_dir == nullptr || log_dir[0] == '\0') {
      log_dir = std::getenv("TMPDIR");
    }
    if (log_dir == nullptr || log_dir[0] == '\0') {
      log_dir = "/tmp";
    }
    ep_cfg.logConfig.filename = std::string(log_dir) + "/materialsip_pjsip.log";
#endif
    ep_cfg.uaConfig.userAgent = "MaterialSIP/1.0";
    ep_cfg.uaConfig.maxCalls = 8;

    const std::string stun = JsonGetString(cfg, "stunServer");
    if (!stun.empty()) {
      ep_cfg.uaConfig.stunServer.push_back(stun);
    }

    ep_cfg.medConfig.noVad = !JsonGetBool(cfg, "vad", false);
    ep_cfg.medConfig.ecTailLen = JsonGetBool(cfg, "ec", true) ? 200 : 0;
    ep_cfg.medConfig.sndAutoCloseTime = 2;

    g_engine.endpoint->libInit(ep_cfg);

    // UDP, TCP, and TLS transports (Schannel on Windows, OpenSSL/MbedTLS on Linux/Android)
    {
      pj::TransportConfig tcfg;
      tcfg.port = 0;
      g_engine.udp_transport =
          g_engine.endpoint->transportCreate(PJSIP_TRANSPORT_UDP, tcfg);
    }
    try {
      pj::TransportConfig tcfg;
      tcfg.port = 0;
      g_engine.tcp_transport =
          g_engine.endpoint->transportCreate(PJSIP_TRANSPORT_TCP, tcfg);
    } catch (...) {
      g_engine.tcp_transport = PJSUA_INVALID_ID;
    }
    try {
      pj::TransportConfig tcfg;
      tcfg.port = 0;
      tcfg.tlsConfig.verifyServer = false;
      tcfg.tlsConfig.verifyClient = false;
      g_engine.tls_transport =
          g_engine.endpoint->transportCreate(PJSIP_TRANSPORT_TLS, tcfg);
    } catch (...) {
      g_engine.tls_transport = PJSUA_INVALID_ID;
    }

    g_engine.endpoint->libStart();
    ApplyDefaultPlatformAudio(g_engine.endpoint->audDevManager());
    ApplyCodecPriorities(JsonGetStringArray(cfg, "codecs"));
    g_engine.initialized = true;
    StartAudioMeterThread();
    return 0;
  } catch (const pj::Error& e) {
    g_engine.EmitError("PJSIP init error: " + e.info());
    g_engine.endpoint.reset();
    return -1;
  } catch (...) {
    g_engine.endpoint.reset();
    return -2;
  }
}

MSIP_API void msip_shutdown(void) {
  StopAudioMeterThread();
  std::lock_guard<std::recursive_mutex> lock(g_engine.mutex);
  if (!g_engine.initialized) {
    return;
  }
  try {
    EnsurePjThreadRegistered();
    g_engine.calls.clear();
    g_engine.account.reset();
    if (g_engine.endpoint) {
      g_engine.endpoint->libDestroy();
      g_engine.endpoint.reset();
    }
#ifdef __ANDROID__
    g_engine.android_log_writer.reset();
#endif
  } catch (...) {
  }
  g_engine.SetCallback(nullptr);
  g_engine.initialized = false;
}

MSIP_API int32_t msip_command(const char* json_payload) {
  if (json_payload == nullptr) {
    return -1;
  }
  const std::string json(json_payload);
  const std::string action = JsonGetString(json, "action");

  std::lock_guard<std::recursive_mutex> lock(g_engine.mutex);
  if (!g_engine.initialized || !g_engine.endpoint) {
    return -2;
  }
  EnsurePjThreadRegistered();
  PruneDisconnectedCallsLocked();

  try {
    if (action == "register_account") {
      g_engine.account.reset();

      const std::string server = JsonGetString(json, "server");
      const std::string domain = JsonGetString(json, "domain", server);
      const std::string proxy = JsonGetString(json, "proxy");
      const std::string username = JsonGetString(json, "username");
      const std::string auth_id = JsonGetString(json, "authId", username);
      const std::string password = JsonGetString(json, "password");
      const std::string display_name = JsonGetString(json, "displayName");
      const std::string transport = JsonGetString(json, "transport", "udp");
      const std::string srtp = JsonGetString(json, "srtp", "disabled");

      g_engine.current_domain = domain;

      pj::AccountConfig acfg;
      const std::string sip_aor = "sip:" + username + "@" + domain;
      acfg.idUri = display_name.empty()
                       ? sip_aor
                       : ("\"" + display_name + "\" <" + sip_aor + ">");

      std::string transport_param;
      if (transport == "tcp") {
        transport_param = ";transport=tcp";
      } else if (transport == "tls") {
        transport_param = ";transport=tls";
      }
      g_engine.current_transport_param = transport_param;

      acfg.regConfig.registrarUri =
          "sip:" + (server.empty() ? domain : server) + transport_param;
      acfg.regConfig.timeoutSec =
          static_cast<unsigned>(std::max(30, JsonGetInt(json, "registerRefreshSec", 300)));

      if (!proxy.empty()) {
        acfg.sipConfig.proxies.push_back("sip:" + proxy + ";lr" + transport_param);
      }

      acfg.sipConfig.authCreds.push_back(
          pj::AuthCredInfo("digest", "*", auth_id, 0, password));

      acfg.natConfig.iceEnabled = JsonGetBool(json, "ice", false);
      acfg.natConfig.contactRewriteUse =
          JsonGetBool(json, "allowRewrite", true) ? 1 : 0;
      acfg.natConfig.udpKaIntervalSec =
          static_cast<unsigned>(std::max(0, JsonGetInt(json, "keepAliveSec", 15)));
      acfg.presConfig.publishEnabled =
          JsonGetBool(json, "publishPresence", false);

      acfg.mediaConfig.srtpSecureSignaling = 0;
      if (srtp == "optional") {
        acfg.mediaConfig.srtpUse = PJMEDIA_SRTP_OPTIONAL;
      } else if (srtp == "mandatory") {
        acfg.mediaConfig.srtpUse = PJMEDIA_SRTP_MANDATORY;
      } else {
        acfg.mediaConfig.srtpUse = PJMEDIA_SRTP_DISABLED;
      }

      if (JsonGetBool(json, "disableSessionTimer", false)) {
        acfg.callConfig.timerUse = PJSUA_SIP_TIMER_INACTIVE;
      }

      g_engine.account = std::make_unique<SipAccountImpl>();
      g_engine.account->create(acfg, true);
      return 0;
    }

    if (action == "unregister") {
      if (g_engine.account) {
        g_engine.account->setRegistration(false);
      }
      return 0;
    }

    if (action == "make_call") {
      if (!g_engine.account) {
        return -3;
      }
      const std::string dest = JsonGetString(json, "destination");
      if (dest.empty()) {
        return -4;
      }
      std::string uri = dest;
      if (uri.rfind("sip:", 0) != 0 && uri.rfind("sips:", 0) != 0) {
        if (uri.find('@') == std::string::npos && !g_engine.current_domain.empty()) {
          uri = "sip:" + uri + "@" + g_engine.current_domain;
        } else {
          uri = "sip:" + uri;
        }
      }
      if (!g_engine.current_transport_param.empty() &&
          uri.find(";transport=") == std::string::npos) {
        uri += g_engine.current_transport_param;
      }

      auto call = std::make_shared<SipCall>(*g_engine.account, PJSUA_INVALID_ID, "outgoing");
      pj::CallOpParam prm(true);
      prm.opt.audioCount = 1;
      prm.opt.videoCount = 0;
      prm.opt.textCount = 0;
      call->makeCall(uri, prm);
      const int id = call->getId();
      if (id >= 0 && !call->is_disconnected_) {
        g_engine.calls[id] = std::move(call);
      }
      return 0;
    }

    if (action == "answer_call") {
      const int id = std::atoi(JsonGetString(json, "callId").c_str());
      auto it = g_engine.calls.find(id);
      if (it == g_engine.calls.end()) return -4;
      pj::CallOpParam prm;
      prm.statusCode = PJSIP_SC_OK;
      it->second->answer(prm);
      return 0;
    }

    if (action == "decline_call") {
      const int id = std::atoi(JsonGetString(json, "callId").c_str());
      auto it = g_engine.calls.find(id);
      if (it == g_engine.calls.end()) return -4;
      pj::CallOpParam prm;
      prm.statusCode = PJSIP_SC_BUSY_HERE;
      it->second->hangup(prm);
      return 0;
    }

    if (action == "hangup_call") {
      const int id = std::atoi(JsonGetString(json, "callId").c_str());
      auto it = g_engine.calls.find(id);
      if (it == g_engine.calls.end()) return -4;
      pj::CallOpParam prm;
      it->second->hangup(prm);
      return 0;
    }

    if (action == "hangup_all") {
      g_engine.endpoint->hangupAllCalls();
      return 0;
    }

    if (action == "set_mute") {
      const int id = std::atoi(JsonGetString(json, "callId").c_str());
      auto it = g_engine.calls.find(id);
      if (it == g_engine.calls.end()) return -4;
      it->second->is_muted_ = JsonGetBool(json, "muted", false);
      it->second->ApplyAudioRouting();
      it->second->EmitCallSnapshot(it->second->getInfo());
      return 0;
    }

    if (action == "set_hold") {
      const int id = std::atoi(JsonGetString(json, "callId").c_str());
      auto it = g_engine.calls.find(id);
      if (it == g_engine.calls.end()) return -4;
      const bool hold = JsonGetBool(json, "held", true);
      pj::CallOpParam prm(true);
      if (hold) {
        it->second->setHold(prm);
      } else {
        prm.opt.flag = PJSUA_CALL_UNHOLD;
        it->second->reinvite(prm);
      }
      it->second->is_held_ = hold;
      it->second->EmitCallSnapshot(it->second->getInfo());
      return 0;
    }

    if (action == "send_dtmf") {
      const int id = std::atoi(JsonGetString(json, "callId").c_str());
      auto it = g_engine.calls.find(id);
      if (it == g_engine.calls.end()) return -4;
      it->second->dialDtmf(JsonGetString(json, "digits"));
      return 0;
    }

    if (action == "blind_transfer") {
      const int id = std::atoi(JsonGetString(json, "callId").c_str());
      auto it = g_engine.calls.find(id);
      if (it == g_engine.calls.end()) return -4;
      std::string dest = JsonGetString(json, "destination");
      if (dest.rfind("sip:", 0) != 0 && !g_engine.current_domain.empty() &&
          dest.find('@') == std::string::npos) {
        dest = "sip:" + dest + "@" + g_engine.current_domain;
      }
      pj::CallOpParam prm;
      it->second->xfer(dest, prm);
      return 0;
    }

    if (action == "attended_transfer") {
      const int src_id = std::atoi(JsonGetString(json, "sourceCallId").c_str());
      const int dst_id = std::atoi(JsonGetString(json, "targetCallId").c_str());
      auto src = g_engine.calls.find(src_id);
      auto dst = g_engine.calls.find(dst_id);
      if (src == g_engine.calls.end() || dst == g_engine.calls.end()) return -4;
      pj::CallOpParam prm;
      src->second->xferReplaces(*dst->second, prm);
      return 0;
    }

    if (action == "merge_conference") {
      for (auto& kv : g_engine.calls) {
        if (!kv.second) continue;
        kv.second->is_in_conference_ = true;
        if (kv.second->is_held_) {
          pj::CallOpParam prm(true);
          prm.opt.flag = PJSUA_CALL_UNHOLD;
          kv.second->reinvite(prm);
          kv.second->is_held_ = false;
        }
        kv.second->EmitCallSnapshot(kv.second->getInfo());
      }
      RebuildConferenceMeshLocked();
      return 0;
    }

    if (action == "split_conference") {
      const int id = std::atoi(JsonGetString(json, "callId").c_str());
      auto it = g_engine.calls.find(id);
      if (it == g_engine.calls.end()) return -4;
      it->second->is_in_conference_ = false;
      pj::CallOpParam prm(true);
      it->second->setHold(prm);
      it->second->is_held_ = true;
      it->second->EmitCallSnapshot(it->second->getInfo());
      return 0;
    }

    if (action == "start_recording") {
      const int id = std::atoi(JsonGetString(json, "callId").c_str());
      auto it = g_engine.calls.find(id);
      if (it == g_engine.calls.end()) return -4;
      const std::string file_path = JsonGetString(json, "filePath");
      const bool ok = it->second->StartRecordingInternal(file_path);
      it->second->EmitCallSnapshot(it->second->getInfo());
      return ok ? 0 : -5;
    }

    if (action == "stop_recording") {
      const int id = std::atoi(JsonGetString(json, "callId").c_str());
      auto it = g_engine.calls.find(id);
      if (it == g_engine.calls.end()) return -4;
      it->second->StopRecordingInternal();
      it->second->EmitCallSnapshot(it->second->getInfo());
      return 0;
    }

    if (action == "set_speaker_volume") {
      g_engine.speaker_volume =
          static_cast<float>(JsonGetDouble(json, "volume", 0.85));
      for (auto& kv : g_engine.calls) {
        if (kv.second) kv.second->ApplyAudioRouting();
      }
      return 0;
    }

    if (action == "set_mic_volume") {
      g_engine.mic_volume =
          static_cast<float>(JsonGetDouble(json, "volume", 0.85));
      for (auto& kv : g_engine.calls) {
        if (kv.second) kv.second->ApplyAudioRouting();
      }
      return 0;
    }

    if (action == "set_audio_devices") {
      pj::AudDevManager& adm = g_engine.endpoint->audDevManager();
      const pj::AudioDevInfoVector2 devs = adm.enumDev2();
      auto exists = [&](int id) {
        for (const auto& d : devs) {
          if (d.id == id) return true;
        }
        return false;
      };
      const std::string in_id = JsonGetString(json, "inputId");
      const std::string out_id = JsonGetString(json, "outputId");
#ifdef _WIN32
      const int default_cap = FindWasapiDefaultDevId(adm);
      const int default_play = default_cap;
      if (!in_id.empty()) {
        const int parsed = (in_id == "default") ? default_cap : std::atoi(in_id.c_str());
        const int target = exists(parsed) ? parsed : default_cap;
        if (target >= 0) adm.setCaptureDev(target);
      }
      if (!out_id.empty()) {
        const int parsed = (out_id == "default") ? default_play : std::atoi(out_id.c_str());
        const int target = exists(parsed) ? parsed : default_play;
        if (target >= 0) adm.setPlaybackDev(target);
      }
#else
      if (!in_id.empty()) {
        if (in_id == "default") {
          adm.setCaptureDev(PJMEDIA_AUD_DEFAULT_CAPTURE_DEV);
        } else {
          const int parsed = std::atoi(in_id.c_str());
          adm.setCaptureDev(exists(parsed) ? parsed : PJMEDIA_AUD_DEFAULT_CAPTURE_DEV);
        }
      }
      if (!out_id.empty()) {
        if (out_id == "default") {
          adm.setPlaybackDev(PJMEDIA_AUD_DEFAULT_PLAYBACK_DEV);
        } else {
          const int parsed = std::atoi(out_id.c_str());
          adm.setPlaybackDev(exists(parsed) ? parsed : PJMEDIA_AUD_DEFAULT_PLAYBACK_DEV);
        }
      }
#endif
      return 0;
    }

    if (action == "update_settings") {
      g_engine.mic_boost = JsonGetBool(json, "micBoost", g_engine.mic_boost);
      ApplyCodecPriorities(JsonGetStringArray(json, "codecs"));
      return 0;
    }

    return -10;
  } catch (const pj::Error& e) {
    g_engine.EmitError("PJSIP command '" + action + "' failed: " + e.info());
    return -20;
  } catch (...) {
    return -21;
  }
}

MSIP_API char* msip_list_audio_devices(void) {
  std::lock_guard<std::recursive_mutex> lock(g_engine.mutex);
  if (!g_engine.initialized || !g_engine.endpoint) {
    return AllocHeapString("[]");
  }
  EnsurePjThreadRegistered();
  try {
    pj::AudDevManager& adm = g_engine.endpoint->audDevManager();
    adm.refreshDevs();
    const pj::AudioDevInfoVector2 devs = adm.enumDev2();
    std::ostringstream oss;
#ifdef _WIN32
    bool has_wasapi = false;
    for (const auto& d : devs) {
      if (d.driver == "WASAPI") {
        has_wasapi = true;
        break;
      }
    }
    oss << "[{\"id\":\"default\",\"name\":\"Windows Default Audio\","
           "\"isInput\":true,\"isOutput\":true,\"isDefault\":true}";
    for (size_t i = 0; i < devs.size(); ++i) {
      const auto& d = devs[i];
      if (has_wasapi && d.driver != "WASAPI") {
        continue;
      }
      if (d.name.find("Wave mapper") != std::string::npos) {
        continue;
      }
      oss << ",{\"id\":\"" << d.id << "\""
          << ",\"name\":\"" << JsonEscape(d.name) << "\""
          << ",\"isInput\":" << (d.inputCount > 0 ? "true" : "false")
          << ",\"isOutput\":" << (d.outputCount > 0 ? "true" : "false")
          << ",\"isDefault\":false}";
    }
#else
    oss << "[{\"id\":\"default\",\"name\":\"System Default Audio\","
           "\"isInput\":true,\"isOutput\":true,\"isDefault\":true}";
    for (size_t i = 0; i < devs.size(); ++i) {
      const auto& d = devs[i];
      oss << ",{\"id\":\"" << d.id << "\""
          << ",\"name\":\"" << JsonEscape(d.name) << "\""
          << ",\"isInput\":" << (d.inputCount > 0 ? "true" : "false")
          << ",\"isOutput\":" << (d.outputCount > 0 ? "true" : "false")
          << ",\"isDefault\":false}";
    }
#endif
    oss << "]";
    return AllocHeapString(oss.str());
  } catch (...) {
    return AllocHeapString("[]");
  }
}

MSIP_API void msip_free_string(char* str) {
  if (str != nullptr) {
    std::free(str);
  }
}

#ifdef __ANDROID__
MSIP_API JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM* vm, void* /*reserved*/) {
  pj_jni_set_jvm(vm);
  return JNI_VERSION_1_4;
}
#endif

}  // extern "C"
