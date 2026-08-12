# MIMIC — Godot Voice Capture & Multiplayer Tech

*Research compiled 2026-08-12. Engine baseline: Godot 4.7.1 stable (released ~July 13, 2026 — [release tag](https://github.com/godotengine/godot/releases/tag/4.7.1-stable)). This doc covers the engine-level "how": capturing each player's microphone, moving audio between players, and what breaks on web exports. For platform strategy (Discord, itch, Steam) see [platforms-and-multiplayer.md](platforms-and-multiplayer.md).*

---

## TL;DR

1. **MIMIC is a record-then-upload game, not a voice-chat game.** Players record a 5–15s imitation, the clip is uploaded, everyone plays it back and votes. That one framing decision deletes ~80% of the hard problems (realtime VOIP, WebRTC, TURN servers, echo cancellation) — players can keep talking over Discord while they play.
2. **Never send audio clips through the multiplayer connection.** Godot's WebSocket buffers default to 64 KB and oversized messages [fail *silently*](https://github.com/godotengine/godot/issues/53924) or [wedge the peer](https://github.com/godotengine/godot/issues/84423). Send clips over plain HTTPS to a tiny server; send only clip *IDs* over the game channel.
3. **On desktop, Godot's native mic recording works today** (`AudioEffectRecord` → WAV). **On web, don't use it** — record in the browser with `MediaRecorder` (JavaScript) instead, which produces small Opus files for free and sidesteps four open engine bugs.
4. **Normalize every clip server-side to Ogg *Vorbis* mono (~48 kbps)** with ffmpeg. Godot 4 natively loads Ogg Vorbis at runtime (`AudioStreamOggVorbis.load_from_buffer()`) on every platform with zero plugins. (Godot cannot play Opus — an `.ogg` containing Opus silently fails: [proposal #12329](https://github.com/godotengine/godot-proposals/issues/12329).)
5. **A 10s clip is ~30 KB as Opus/24kbps or ~60 KB as Vorbis/48kbps vs 1.76 MB as Godot's default WAV** — a ~59× difference that decides whether a round of 8 clips is 240 KB or 14 MB.

---

## 1. Capturing the microphone in Godot 4

### The APIs

| API | Role | Notes |
|---|---|---|
| `AudioStreamMicrophone` | Put on an `AudioStreamPlayer` → feeds live mic input into an audio bus | Pair with a capture/record effect on that bus ([class docs](https://docs.godotengine.org/en/stable/classes/class_audiostreammicrophone.html)) |
| `AudioEffectRecord` | Bus effect → records into an `AudioStreamWAV`, has `save_to_wav()` | The simple path for "record a clip" ([class docs](https://docs.godotengine.org/en/stable/classes/class_audioeffectrecord.html)) |
| `AudioEffectCapture` | Bus effect → ring buffer of raw 32-bit float PCM frames | The classic VOIP-style tap ([class docs](https://docs.godotengine.org/en/stable/classes/class_audioeffectcapture.html)) |
| `AudioServer.get_input_frames()` | **New in Godot 4.6** — direct access to the input buffer | Added because the `AudioEffectCapture` route suffered input/output rate-drift ([context: twovoip README](https://github.com/goatchurchprime/two-voip-godot-4)); prefer this on 4.6+ for raw capture |

### Required settings

- **`audio/driver/enable_input = true`** (Project Settings → Audio → Driver → Enable Input) — without it you record silence ([official tutorial](https://docs.godotengine.org/en/stable/tutorials/audio/recording_with_microphone.html)).
- iOS: Audio → General → iOS → Session Category = `Record` or `Play and Record`; the export needs a microphone usage description (see [#30307](https://github.com/godotengine/godot/issues/30307)).
- Android: `RECORD_AUDIO` permission in the export preset; verify the runtime permission prompt actually fires ([#26506](https://github.com/godotengine/godot/issues/26506)).

### Canonical record→WAV flow (desktop)

```gdscript
var idx := AudioServer.get_bus_index("Record")
var effect: AudioEffectRecord = AudioServer.get_bus_effect(idx, 0)
effect.set_recording_active(true)
# ... player performs ...
effect.set_recording_active(false)
var clip: AudioStreamWAV = effect.get_recording()
$AudioStreamPlayer.stream = clip   # instant local playback for "keep it / redo"
clip.save_to_wav("user://clip.wav")
```

Official working demo: [`audio/mic_record` in godot-demo-projects](https://github.com/godotengine/godot-demo-projects/tree/master/audio/mic_record).

**Tip that saves a playtest:** [#69755 "Audio Mic Recording results in silence"](https://github.com/godotengine/godot/issues/69755) has been open since 2022 (still active May 2026) — mic capture is flaky on some machines. Build a mic level meter + "play back your own clip" confirmation into the lobby so every player verifies their mic *before* round 1.

### ⚠️ Microphone on **web exports** — the honest status (2026)

- **Raw capture works** — proven by current bug reports that require live mic frames to reproduce ([#118599](https://github.com/godotengine/godot/issues/118599), [#118677](https://github.com/godotengine/godot/issues/118677)) and by [twovoip's live in-browser demo](https://goatchurch.itch.io/twovoip-mqtt).
- **`AudioEffectRecord` is broken on web** — [#102316](https://github.com/godotengine/godot/issues/102316), open since Feb 2025, no fix version.
- **Sample-vs-Stream trap:** since 4.3, web defaults to "Sample" playback which **bypasses audio buses entirely, silently disabling all bus effects** including capture/record ([#95991](https://github.com/godotengine/godot/issues/95991)). Fix: `Audio → General → Default Playback Type.web = Stream`.
- **Loud-input crackle:** web mic samples overflow int16 on loud input ([#118599](https://github.com/godotengine/godot/issues/118599), fix pending review) — and "loud" is the *normal* case in a shouting party game.
- Mic requires a **secure context** (HTTPS; localhost exempt) ([web export docs](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)).

**Recommendation: on web, don't fight this.** Record in the browser via `getUserMedia` + [`MediaRecorder`](https://developer.mozilla.org/en-US/docs/Web/API/MediaRecorder) (produces WebM/Opus at ~24 kbps — ~30 KB per 10s), driven from Godot through [`JavaScriptBridge`](https://docs.godotengine.org/en/stable/tutorials/platform/web/javascript_bridge.html) (JS typed arrays convert straight to `PackedByteArray`), or upload directly from JS with `fetch()`. One decision, four engine bugs dodged. Expect to write ~100 lines of glue; no ready-made addon wraps this today.

---

## 2. Web export constraints (matter for itch.io and Discord)

- **Single-threaded web export is the default in current Godot** (`variant/thread_support = false`, [verified in engine source](https://github.com/godotengine/godot/blob/master/platform/web/export/export_plugin.cpp)) and it **removes the COOP/COEP header requirement** entirely ([web export docs](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html), [4.3 progress report](https://godotengine.org/article/progress-report-web-export-in-4-3/)).
- **Keep it single-threaded.** itch.io's SharedArrayBuffer support relies on `coep: credentialless`, which Safari and Firefox-for-Android don't support ([itch.io blog](https://itch.io/blog/456223/godot-cross-origin-isolation-and-sharedarraybuffers)), and the Godot-in-Discord community plugin states flatly: *"Godot 4 builds will not work in Discord if you have thread support enabled"* ([kuylar/discord-embedded-godot](https://github.com/kuylar/discord-embedded-godot)).
- If you ship any GDExtension (e.g. twovoip) on web, tick `variant/extensions_support`.
- Safari/iOS: prefer Chromium for testing; audio can't start until a user tap ("AudioContext was not allowed to start") — gate round start behind a button press.

---

## 3. VOIP / audio plugin landscape (2026 triage)

| Project | Godot version | Status | Verdict for MIMIC |
|---|---|---|---|
| [**twovoip** (goatchurchprime/two-voip-godot-4)](https://github.com/goatchurchprime/two-voip-godot-4) | 4.6+ | **Active** (releases through May 2026); Opus encode/decode + RNNoise; ships web wasm builds (threaded + non-threaded); [live HTML5 demo](https://goatchurch.itch.io/twovoip-mqtt) | ⭐ The one to use *if* you need in-engine Opus. Single-maintainer risk — keep it behind a thin wrapper. **Not currently listed in awesome-godot.** |
| [godot-voip](https://github.com/ikbencasdoei/godot-voip) | 3.x only | Unmaintained (self-declared "Godot 4: unavailable") | ❌ |
| [one-voip-godot-4](https://github.com/RevoluPowered/one-voip-godot-4) | 4.x | Deprecated — README redirects to twovoip | ❌ |
| [godot4-opus](https://github.com/microtaur/godot4-opus) | 4.x | Encode-only, Windows-only | ❌ |
| GodotSteam Steam Voice ([docs](https://godotsteam.com/tutorials/voice/)) | 4.x | Active — but note the project's **GitHub repos were archived July 2026; development moved to Codeberg** | ⚠️ Only for a Steam-exclusive desktop build |

**Engine gap to internalize: Godot has no native Opus support** — it decodes only Ogg Vorbis, MP3, and WAV ([#1706](https://github.com/godotengine/godot/issues/1706), [proposal #12329](https://github.com/godotengine/godot-proposals/issues/12329)). Hence the server-side-Vorbis pattern below.

---

## 4. Moving clips between players

### Multiplayer peer options

| Peer | Desktop | Web export | Extra infra |
|---|---|---|---|
| `ENetMultiplayerPeer` (UDP) | ✅ | ❌ | none — host is the server |
| `WebSocketMultiplayerPeer` | ✅ | ✅ (client) | a WebSocket server (browsers can't host one) |
| `WebRTCMultiplayerPeer` | needs GDExtension | ✅ built-in | signaling server + STUN/TURN |

([High-level multiplayer docs](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html), [WebRTC docs](https://docs.godotengine.org/en/stable/tutorials/networking/webrtc.html), [official signaling demo](https://github.com/godotengine/godot-demo-projects/tree/master/networking/webrtc_signaling).)

**Skip WebRTC for MIMIC.** Turn-based clip exchange gains nothing from P2P latency; you'd inherit signaling, NAT traversal, TURN bandwidth bills, and a native extension whose [last release was July 2024](https://github.com/godotengine/webrtc-native/releases). WebSockets (or ENet on desktop) for control messages is plenty.

### The blob rule

A 10s clip at Godot's default recording settings is **1.76 MB — 27× over the default 64 KB WebSocket buffer**, and oversized messages fail *silently* ([#53924](https://github.com/godotengine/godot/issues/53924)) or wedge the connection with no error ([#84423](https://github.com/godotengine/godot/issues/84423)). This manifests as "the game randomly freezes for one player." So:

```
[player device] --HTTPS POST clip--> [tiny storage server] --id--> broadcast over game channel
[every client]  --HTTPS GET  clip <-- [tiny storage server] <-id--  ...then plays & votes
```

Use `HTTPRequest` with the raw `PackedByteArray` as the POST body (`Content-Type: audio/wav`); Godot has no built-in multipart ([proposal #8520](https://github.com/godotengine/godot-proposals/issues/8520)), and you don't need it.

### Clip size math (10 seconds)

| Format | 10 s clip | 8 players × 10 s |
|---|---|---|
| WAV 16-bit stereo 44.1 kHz (Godot default) | **1.76 MB** | 14.1 MB |
| WAV 16-bit mono 22.05 kHz | 441 KB | 3.5 MB |
| IMA-ADPCM mono 22.05 kHz (`AudioStreamWAV.FORMAT_IMA_ADPCM`, no deps) | ~110 KB | ~0.9 MB |
| **Ogg Vorbis ~48 kbps mono (Godot-native playback)** | **60 KB** | 480 KB |
| **Opus 24 kbps mono (browser MediaRecorder output)** | **30 KB** | 240 KB |

### The unifying pattern

**Normalize server-side to Ogg Vorbis mono ~48 kbps** (`ffmpeg -c:a libvorbis` — *never* `libopus`) and every client on every platform plays clips with native, plugin-free runtime loading:

```gdscript
var stream := AudioStreamOggVorbis.load_from_buffer(downloaded_bytes)
$AudioStreamPlayer.stream = stream
$AudioStreamPlayer.play()
```

([Runtime loading docs](https://docs.godotengine.org/en/stable/tutorials/io/runtime_file_loading_and_saving.html); watch [#88226](https://github.com/godotengine/godot/issues/88226) re: load-after-export.)

---

## 5. Backend services with Godot SDKs

| Service | Godot 4 status | Fit |
|---|---|---|
| [**Supabase**](https://github.com/supabase-community/godot-engine.supabase/tree/4.x) (Storage + Postgres, REST) | community 4.x branch; or just use `HTTPRequest` directly | ⭐ Simplest match for MIMIC's real need: signed-URL clip storage + a rooms table. Generous free tier. |
| [**Nakama**](https://github.com/heroiclabs/nakama-godot) (open-source game server) | GDScript client, actively maintained (commits Aug 2026) — **track `master`; the last tagged release is stale (Mar 2024)** | ⭐ If you want proper auth/matchmaking/realtime rooms later. Self-hostable free. |
| [Firebase (GodotNuts)](https://github.com/GodotNuts/GodotFirebase) | GDScript, active | ✅ Alternative to Supabase |
| [Epic Online Services + Godot plugin](https://github.com/3ddelano/epic-online-services-godot) | 4.2+; [EOS Voice is genuinely free](https://www.epicgames.com/site/en-US/news/epic-online-services-launches-free-in-game-voice-and-easy-anti-cheat) | ⚠️ Wrong shape: realtime channel voice (not recordable clips) and **no web export support** |
| [GodotSteam](https://godotsteam.com) | Active, but moved to Codeberg (GitHub archived Jul 2026) | ⚠️ For an eventual Steam build; desktop-only |
| W4 Cloud (W4 Games) | ⚠️ Uncertain: W4 killed its "W4 Build" product with a Jan 2026 migration deadline ([coverage](https://gamefromscratch.com/w4-games-kill-off-w4-build/)); no 2026 W4 Cloud status found | ⚠️ Verify before depending on it |
| Colyseus | Godot SDKs in flux (official native-sdk "in progress"); notably has a [Discord Embedded SDK guide](https://colyseus.io/blog/discord-embedded-sdk/) | ⚠️ Riskier than Nakama for Godot today |

From this repo's own list ([README](../../README.md)): [Netfox](https://github.com/foxssake/netfox) is rollback netcode — wrong paradigm for a turn-based game, but its sibling **netfox.noray** (NAT punchthrough brokering) is genuinely useful for a desktop playtest without port forwarding. `godot-enet-better`, `menip/godot_speech_to_text`, and `portaudio` are all Godot-3-era and superseded by engine features. The list's GodotSteam link points at the archived GitHub repo, and twovoip is missing — two easy list PRs if you want them.

---

## 6. Recommended stacks

### (a) Tonight's playtest (desktop host + remote friends)

1. Godot 4.7.1, desktop export. Set `audio/driver/enable_input = true` first.
2. Capture with `AudioStreamMicrophone` + `AudioEffectRecord` → mono 22.05 kHz, `FORMAT_IMA_ADPCM` → ~110 KB per 10s clip, zero plugins.
3. `ENetMultiplayerPeer` for lobby/votes (host = server). If port-forwarding annoys you, add [netfox.noray](https://github.com/foxssake/netfox) or have everyone join a Tailscale network.
4. Clip delivery via a ~30-line HTTP endpoint on the host machine (or Supabase Storage) — IDs over ENet, bytes over HTTP.
5. Skip Opus, twovoip, WebRTC, Nakama, Steam — all addable later without rewriting the game loop.
6. Lobby mic-check screen (level meter + hear-yourself) before round 1.

### (b) Web / Discord Activity build

1. Godot 4.7.1 web export, **thread support OFF** (default), Compatibility renderer.
2. **Capture in the browser** (`getUserMedia` + `MediaRecorder`, ~24 kbps Opus) via `JavaScriptBridge` — not Godot's audio driver. (That works on itch/your own site; inside a Discord Activity even the iframe's JS is denied mic access, so there capture happens on the players' phone controller pages.)
3. Upload from JS with `fetch()`; server transcodes to **Ogg Vorbis mono**; all clients play via `AudioStreamOggVorbis.load_from_buffer()`.
4. `WebSocketMultiplayerPeer` → small room server (Supabase Realtime / Nakama / hand-rolled Node) for control messages.
5. In Discord: all traffic must route through Discord's proxy domain (`<app_id>.discordsays.com`) — see [platforms-and-multiplayer.md](platforms-and-multiplayer.md).
6. Gate all audio behind an explicit tap (browser autoplay policy).

---

## Top technical risks

1. **🔴 Confirmed: no microphone inside a Discord Activity iframe** — the Activity iframe's permissions policy omits `microphone`, so `getUserMedia` is denied, and the SDK never exposes voice-channel audio ([embedded-app-sdk issue #363](https://github.com/discord/embedded-app-sdk/issues/363)). The companion phone page (players record on their own phones) *is* the Discord architecture — re-verify on current clients before building. (Full detail in [platforms-and-multiplayer.md](platforms-and-multiplayer.md).)
2. **🔴 Godot's web audio-input stack is bug-ridden** ([#102316](https://github.com/godotengine/godot/issues/102316), [#118599](https://github.com/godotengine/godot/issues/118599), [#118677](https://github.com/godotengine/godot/issues/118677), [#95991](https://github.com/godotengine/godot/issues/95991)) — mitigated entirely by browser-side MediaRecorder capture.
3. **🟠 Silent failures on oversized multiplayer messages** ([#53924](https://github.com/godotengine/godot/issues/53924), [#84423](https://github.com/godotengine/godot/issues/84423)) — mitigated by the blob rule: clips over HTTP, never over the peer.
4. **🟠 No native Opus in Godot** — mitigated by server-side transcode to Vorbis (or twovoip if you accept a GDExtension).
5. **🟠 Ecosystem decay** — GodotSteam left GitHub (Jul 2026), webrtc-native stale (Jul 2024), W4 Build killed (Jan 2026 deadline), most VOIP plugins dead. Prefer engine-native APIs + plain HTTP; wrap any third-party SDK behind a thin interface.
