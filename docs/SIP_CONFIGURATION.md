# SIP configuration and troubleshooting

This guide explains how to configure SIP accounts, security options, audio devices, and diagnostics in MaterialSIP.

## Adding a SIP account

1. Click the account status capsule at the top of the window to open **SIP accounts**.
2. Click **Add account** (or **+** on compact windows).
3. Fill in the connection fields:
   - **SIP server:** host and optional port, for example `pbx.example.com:5061`.
   - **Domain:** SIP realm/domain (defaults to the SIP server value if left blank).
   - **Username:** SIP extension or user part of the AoR (`sip:<username>@<domain>`).
   - **Password:** digest authentication password (encrypted locally via DPAPI on Windows).
   - **Display name:** optional Caller ID name shown in outgoing `From` headers.
   - **Transport:** `UDP`, `TCP`, or `TLS`.
   - **Media encryption (SRTP):** `Disabled`, `Optional` (SDES), or `Mandatory` (SDES).

### Advanced account options

Expand **Advanced** in the account editor to configure:
- **SIP proxy:** outbound proxy URI (configured with `;lr`).
- **Auth ID:** separate digest authentication username if different from the SIP username.
- **ICE:** enable Interactive Connectivity Establishment for NAT traversal.
- **Publish presence:** enable SIP `PUBLISH`.
- **Allow contact rewrite:** let PJSIP update `Contact` headers after NAT detection.
- **Disable session timers:** turn off RFC 4028 session timers (`PJSUA_SIP_TIMER_INACTIVE`) for PBXes that reject `Session-Expires`.
- **Dialing prefix / dial plan / voicemail:** optional dialing helpers.
- **Register refresh (s)** and **Keep-alive (s):** SIP registration TTL and UDP keep-alive interval.

## Switching between Native PJSIP and Demo mode

Open **Settings -> Telephony engine**:
- **Native PJSIP (`pjsua2`):** real SIP registration and RTP/SRTP audio calls. Requires `materialsip_core.dll` (Windows) or `libmaterialsip_core.so` (Linux).
- **Demo simulator:** simulates registration, incoming calls, active call timers, transfers, conferences, and audio level meters without network access.

## Audio devices and codecs

Open **Settings -> Audio**:
- **Windows:** MaterialSIP defaults to **WASAPI** (`Windows Default Audio`) and filters out duplicate legacy WMME/Wave mapper entries when WASAPI devices are present.
- **Linux:** MaterialSIP uses the system default audio device (ALSA / PulseAudio / PipeWire) and lists all devices exposed by PJSIP.
- **Microphone boost, VAD, and Echo Cancellation (EC):** configurable in Settings and forwarded to PJSIP (`noVad`, `ecTailLen`).
- **Codec priority:** Opus (`opus/48000`), G.722 (`G722/16000`), G.711 A-law (`PCMA/8000`), and G.711 u-law (`PCMU/8000`) can be enabled and prioritized in Settings.

## Transfers, conferencing, and recording

- **Blind transfer:** transfers the active call directly to a target extension or SIP URI (`REFER`).
- **Attended transfer:** dials a consultation call to the second party; once connected, open **Transfer** again to complete the attended transfer (`REFER` with `Replaces`).
- **Conference:** add a second call from the active call screen and click **Conference** to mesh all active calls on PJSIP's conference bridge. Use **Split** to pull an individual participant back to hold.
- **Recording:** saves mixed local and remote audio to WAV in the configured recordings folder.

## Diagnostics and PJSIP logs

MaterialSIP writes detailed PJSIP SIP/SDP/media traces to a local log file:
- **Windows:** `%TEMP%\materialsip_pjsip.log`
- **Linux:** `$XDG_RUNTIME_DIR/materialsip_pjsip.log` (fallback: `$TMPDIR` or `/tmp/materialsip_pjsip.log`)

### Common issues

| Symptom | What to check |
| :--- | :--- |
| Registration shows `401`/`403` | Verify **Username**, **Auth ID** (if required by your PBX), **Password**, and **Domain**. |
| Registration times out on TLS | Confirm the server port (often `5061` or a custom port) is appended to **SIP server** and **Transport** is set to `TLS`. |
| Call connects with no audio | Check **Settings -> Audio** output/input devices and confirm speaker/mic sliders are not at `0%`. On servers requiring encrypted media, set **SRTP** to `Optional` or `Mandatory`. |
| Call drops immediately after answer | Inspect `materialsip_pjsip.log` for SDP codec mismatch or `488 Not Acceptable Here`; verify enabled codecs and SRTP mode match the PBX. |
| Native engine unavailable | Run `scripts/build_native.ps1` (Windows) or `scripts/build_native_linux.sh` (Linux) so `materialsip_core` is built and placed next to the executable. |
