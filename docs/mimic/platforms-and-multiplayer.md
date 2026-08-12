# MIMIC — Platforms, Multiplayer & Hosting Research

*Research compiled 2026-08-12. Covers: what Discord Activities actually are and whether MIMIC can live there, how to playtest with remote friends this week for ~$0, and the realistic platform landscape for a published voice party game. Engine-level details (mic capture code, clip transport) live in [godot-voice-tech.md](godot-voice-tech.md).*

---

## TL;DR

1. **Your Discord instinct is right, and it's a public platform** — the "NYT Wordle on Discord" thing is a [Discord Activity](https://github.com/discord/embedded-app-sdk); Wordle runs on the *same* Embedded App SDK any developer can use for free ([Wordle FAQ](https://support-apps.discord.com/hc/en-us/articles/31598005086359-Wordle-FAQ)). NYT's deal was about licensing/promotion, not private APIs.
2. **One hard wall: an Activity cannot capture microphones.** Discord's Activity iframe omits the microphone permission, so `getUserMedia` is denied, and the SDK exposes only "user started/stopped speaking" events — never audio ([embedded-app-sdk issue #363](https://github.com/discord/embedded-app-sdk/issues/363)).
3. **The answer is the architecture MIMIC wants anyway: phones as microphones.** Players scan a room code, a plain web page on their phone records the imitation, the shared screen plays it back. **Jackbox shipped exactly this in October 2025** — *Hear Say* in Party Pack 11 records player dialogue via phone browsers ([Hear Say](https://www.jackboxgames.com/games/hear-say)) — and AirConsole has supported phone-mic gameplay for years ([docs](https://developers.airconsole.com/smartphones-as-controllers)). Validation, and a competitor to study.
4. **You can playtest with remote friends this week for $0**: game runs on your machine, friends watch via Discord screenshare, their phones hit your room server through a free [Cloudflare Tunnel](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/), clips upload as small files. No publishing, no accounts, no fees.
5. **Launch shortlist: Discord Activities + Steam + your own web domain.** Backend costs at playtest scale round to **$0/month** on Cloudflare's free tier. Twitch is an *audience-interactivity layer* (Extensions for crowd voting), not a place games are hosted — its game store closed in 2018.

---

## 1. Discord Activities — the dream platform, demystified

**What they are.** An Activity is *your web app* running in an iframe inside Discord (voice channels, DMs, group DMs), launched from the App Launcher. The [Embedded App SDK](https://github.com/discord/embedded-app-sdk) (MIT-licensed, GA since March 2024) handles handshake and communication with the Discord client. Since Godot exports to HTML5, a Godot game can be an Activity (§4).

**What it costs: nothing to build or publish.** Create an app in the Developer Portal, enable Activities, wire the SDK. You must run a small backend for the OAuth token exchange (your room server does double duty).

**The defining constraint — the proxy.** Activities are sandboxed behind Discord's proxy at `<application_id>.discordsays.com` with a strict CSP: direct requests to external domains are blocked; your backend/WebSocket endpoints must be registered as **URL Mappings**, and the SDK's [`patchUrlMappings()`](https://github.com/discord/embedded-app-sdk/blob/main/patch-url-mappings.md) monkey-patches `fetch`/`WebSocket`/`XMLHttpRequest` so third-party code works through the proxy. Plan every asset and socket around this from day one.

**Free private testing (this is your playtest venue #2).** Unverified Activities are launchable by your app team plus up to **50 named App Testers**, in servers with **fewer than 25 members** ([verified vs unverified](https://support-dev.discord.com/hc/en-us/articles/26576097154199-What-are-Verified-and-Unverified-Activities)). That's friends-and-family testing inside real Discord, free.

**Going public.** Requires app **verification**; verified Activities get App Directory discovery and escape the 25-member cap ([discovery](https://support-dev.discord.com/hc/en-us/articles/21204493235991-How-Can-Users-Discover-and-Play-My-Activity)). Current verification strictly enforces **mobile compatibility** (touch input, safe-area rendering) — design for phones from the start.

**Monetization.** Discord IAP (subscriptions + one-time purchases): developers keep **85% on the first $1M cumulative gross, then 70%** (effective June 2024) ([payout policy](https://support-dev.discord.com/hc/en-us/articles/17299902720919-Premium-Apps-Payout)). Discord keeps investing here (Orbs currency 2025, In-Game Commerce Dec 2025 — [TechCrunch](https://techcrunch.com/2025/12/02/discord-users-can-now-buy-in-game-items-without-leaving-the-platform)).

**The audience-fit proof:** [Death by AI](https://discord.com/application-directory/1194351737264406548), a third-party party game, hit **~5M players in its first week** as an Activity ([Discord case study](https://discord.com/build-case-studies/playroom)). Gartic Phone and Chess in the Park are long-running third-party Activities. Party-game players are literally already sitting in voice channels.

## 2. The hard wall: no microphone inside the Activity iframe

This is the single most important platform fact for MIMIC:

- **`getUserMedia` is blocked.** The Activity iframe's permissions policy omits `microphone`, so browser mic capture is denied regardless of user consent. Stated verbatim in the SDK's own issue tracker by a karaoke-app developer: *"third-party developers cannot access the user's microphone stream via getUserMedia because the Activity iframe lacks the microphone permission policy"* ([issue #363](https://github.com/discord/embedded-app-sdk/issues/363), open, no maintainer commitment as of Aug 2026).
- **Voice-channel audio is not exposed either** — by design, for privacy. The SDK surfaces only `SPEAKING_START`/`SPEAKING_STOP` and mute/deafen metadata. No PCM, no streams.

**Workarounds, in order of sanity:**

1. **Companion phone page (recommended — and it's the Jackbox architecture anyway):** the Activity renders the shared game screen inside Discord; each player's *phone* opens your room-code URL in a normal browser (full `getUserMedia` rights) and records/uploads clips. The SDK's `openExternalLink` command can bounce players there. Bonus: the same controller page serves the Steam build, the web build, and streamers' audiences — one investment, every platform.
2. **Bot-in-channel recording:** a bot joins the voice channel and receives per-user Opus streams server-side (discord.js voice receive — [guide](https://v12.discordjs.guide/voice/receiving-audio.html)). Tempting because players wouldn't touch their phones, but voice receive is **not officially supported by Discord**, and recording people's voice channel audio puts consent/privacy burdens on you. Treat as an experiment, not a foundation.

## 3. Phones-as-mics: validated twice over

- **Jackbox Party Pack 11 — *Hear Say* (released Oct 23, 2025):** 2–8 players **record dialogue and sound effects from their phones** at jackbox.tv; mic permission is requested on join; clips play back on the shared screen ([game page](https://www.jackboxgames.com/games/hear-say), [announcement](https://www.jackboxgames.com/blog/introducing-the-fourth-game-in-party-pack-11-hear-say)). The genre leader shipped MIMIC's capture architecture across Steam and consoles ten months ago. Two readings, both useful: the architecture is proven at commercial scale, and MIMIC needs a differentiating angle (its movie-mimicry framing, scoring, solo/streamer modes — that's design work, not tech risk).
- **AirConsole** (screen + phones platform, 190+ games): supports **microphone input on phone controllers** via getUserMedia/WebRTC ([developer guidelines](https://developers.airconsole.com/smartphones-as-controllers)); they shipped a karaoke game on it back in 2016 ([engineering blog](http://blog.airconsole.com/2016/02/airconsole-karaoke-machine-technology.html)). Also worth knowing as a *distribution channel* later (smart TVs, and cars — [Audi deal, June 2025](https://www.globenewswire.com/news-release/2025/06/26/3106037/0/en/AirConsole-and-Audi-Drive-a-New-Era-of-In-Car-Gaming.html)).
- Jackbox games are routinely played with **remote** friends over Discord screenshare + phones ([guide](https://hexeum.net/guides/how-to-stream-jackbox-party-games-on-twitch/)) — exactly the playtest flow in §5.

**The round-trip, concretely:**

```mermaid
sequenceDiagram
    participant P as Player's phone (browser)
    participant S as Room server + storage
    participant H as Shared screen (Godot host / Activity)
    H->>S: create room → code "MIMIC-42"
    P->>S: join room, WebSocket
    H->>H: plays the prompt clip
    P->>P: getUserMedia + MediaRecorder (5–15s imitation)
    P->>S: POST clip (~30–80 KB webm/opus)
    S-->>H: clip ready (id)
    H->>S: GET clip(s)
    H->>H: playback for the group → voting on phones
    P->>S: vote
    S-->>H: tallies → scoreboard
```

## 4. Godot inside a Discord Activity

It works — community templates exist — with known rules:

- **Single-threaded web export is mandatory** ("Godot 4 builds will not work in Discord if you have thread support enabled" — [kuylar/discord-embedded-godot](https://github.com/kuylar/discord-embedded-godot), the GDScript SDK wrapper; same instruction in [Robo.js's Godot template](https://robojs.dev/templates/discord-activities/godot) and [Svelcordot](https://github.com/TheSleepyKoala/Svelcordot)). Threaded builds need cross-origin-isolation headers Discord's iframe doesn't provide. Single-threaded is Godot's default web export now anyway.
- **Everything through the proxy**: assets, `.wasm`/`.pck`, WebSockets — via URL mappings + `patchUrlMappings()` (§1).
- **Shrink the build**: default Godot 4 wasm is ~40 MB; brotli + build-profile minification gets radical reductions (93 MB → 6.4 MB case study: [Popcar's guide](https://popcar.bearblog.dev/how-to-minify-godots-build-size/)). Slow first paint kills Activities, and mobile compatibility is a verification requirement.
- Full engine-side detail (audio playback quirks, JS bridge capture): [godot-voice-tech.md](godot-voice-tech.md).

## 5. Playtesting with remote friends, ranked by effort

**Build the phone mic page first, whatever else you do** — a single HTML page (room code → `getUserMedia` → `MediaRecorder` → POST). Every path below reuses it, and it sidesteps Godot's web-mic bugs entirely.

1. **This week, $0 — local host + tunnel + screenshare.** Game + room server run on your machine; friends join your normal Discord voice call and watch via screenshare; their phones open the controller page through a **[Cloudflare Tunnel](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/)** (free, unlimited bandwidth, gives you the HTTPS that phone mic permission requires). Avoid ngrok's free tier now (1 GB/month, 2-hour sessions, interstitial page — [comparison](https://merginit.com/blog/19062026-free-developer-tunnels-comparison)); [Tailscale Funnel](https://tailscale.com/kb/1223/funnel) also works if you already use Tailscale.
2. **Async testers — itch.io, $0.** Password-protected page hosting the single-threaded Godot web export + the same controller flow. Mic-driven browser games are an established category on itch ([voice-controlled games list](https://itch.io/games/html5/input-voice)), though you should upload a 10-minute `getUserMedia` test page first to confirm (verify on iOS Safari specifically). Also validates the exact export profile Discord needs.
3. **The real thing — unverified Discord Activity, $0.** Your ≤50 App Testers in a <25-member server, Activity shows the shared screen, phones do the mics (§2). One-time setup: OAuth exchange endpoint, URL mappings, single-threaded build.
4. **Steam Playtest — later, $100.** Free feature, but hangs off a registered app ($100 Steam Direct fee, [recoupable at $1k gross](https://partner.steamgames.com/doc/gettingstarted/appfee)); a desktop build with remote friends still needs the phone-mic pages, so it adds distribution polish, not capability ([Playtest docs](https://partner.steamgames.com/doc/features/playtest)).

## 6. Publishing platforms for a voice party game (2026)

| Platform | Cost | Mic reality | Fit |
|---|---|---|---|
| **Discord Activities** | Free; verification to go public; IAP 85/15→70/30 | No in-iframe mic → phones (§2) | ⭐ Best audience fit in games: players already in voice chat; Death by AI precedent |
| **Steam** | $100/app | **Remote Play Together does NOT forward remote mics** — it streams video and forwards *controllers* only ([RPT](https://store.steampowered.com/remoteplay)); Steamworks has a Voice API for native builds ([docs](https://partner.steamgames.com/doc/features/voice)) | ⭐ The Jackbox model: host owns the game, everyone joins by phone — RPT not even required. Proven party-pack sales channel |
| **Own web domain (+ itch mirror)** | ~$10/yr | Full `getUserMedia` control | ⭐ The canonical room-code URL (`play.mimic.game`) that every other platform's phones point at; zero gatekeepers |
| **itch.io** | Free (default 10% rev share, [configurable](https://www.gamedeveloper.com/business/itch-io-launches-open-revenue-sharing)) | Browser mic works in practice | Launch/feedback venue; small discovery ceiling |
| Mobile app stores | $99/yr (Apple), $25 (Google) | Full native mic | **Unnecessary at first** — the browser controller page beats a native companion app (zero install friction); revisit only for a full mobile SKU |
| Consoles | Devkits + cert | Phones are the mics (Jackbox PP11 precedent) | Party-pack stage, much later |

## 7. Twitch's actual role

- **Not a store** (game/in-game sales ended **Nov 27, 2018** — [dev forum notice](https://discuss.dev.twitch.com/t/game-and-in-game-sales-discontinued/18661)), **not a watch-party host anymore** (Watch Parties ended **April 2, 2024** — [Engadget](https://www.engadget.com/twitch-is-ending-its-pandemic-era-prime-video-watch-parties-110004438.html)), and its own voice game **Twitch Sings died Jan 1, 2021** amid the music-licensing crisis ([Kotaku](https://kotaku.com/twitch-sings-is-shutting-down-on-january-1-1844958607)).
- **What it offers MIMIC:** [Extensions](https://dev.twitch.tv/docs/extensions/) — interactive overlays with Bits-powered voting. The precedent is Jackbox's [Audience Kit](https://www.jackboxgames.com/blog/the-jackbox-audience-kit-twitch-extension-is-now-available): up to 10,000 Twitch viewers join a game's audience and vote from the player. "The crowd votes on your imitation" is a natural MIMIC extension — as *marketing*, after launch.
- **The DMCA tie-in to content strategy:** Twitch mutes VODs, deletes clips, and strikes channels over unlicensed audio ([music guidelines](https://legal.twitch.com/en/legal/music/20231407/)). If MIMIC's prompts were copyrighted movie clips, streaming MIMIC would be hazardous — so the [content-licensing strategy](content-licensing.md) (PD + original + text prompts) is what makes MIMIC *streamer-safe*, which for a party game is the growth channel.

## 8. Backend & infrastructure costs

What MIMIC needs: WebSocket rooms (codes, lobby, votes) + blob storage for short clips + static hosting. As of 2026:

- **Best free fit: Cloudflare Workers + Durable Objects + R2.** Durable Objects (purpose-built for room-based games, WebSocket hibernation makes idle rooms ~free) are **on the free tier** (100K req/day); R2 gives **10 GB storage free with zero egress fees** ([Workers pricing](https://developers.cloudflare.com/workers/platform/pricing/), [DO pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/)). Hardened tier: $5/mo.
- The old standbys changed: **Fly.io's free tier is gone**, **Railway's free tier is gone**, **Render's free tier cold-starts after 15 min idle** (bad for "join my room now"). ([comparison](https://hostim.dev/blog/render-vs-railway-vs-fly-pricing/))
- **Realtime voice services are unnecessary** for record-then-vote — but if a live mode ever appears: LiveKit Cloud 5,000 participant-min/mo free (and self-hostable OSS), Daily and Agora ~10,000 min/mo free ([LiveKit pricing](https://livekit.com/pricing)).
- **The math at 50 concurrent playtesters:** a 10s clip at 24–32 kbps ≈ 30–80 KB; a full 10-round, 8-player game ≈ 80 clips ≈ **3–6 MB per session**; a month of nightly playtests ≈ 1–3 GB transfer, <1 GB retained. **Effectively $0/month.**

## 9. Open risks to verify hands-on (in order)

1. **Re-confirm the Activity mic block on current Discord clients** (desktop *and* mobile) with a 20-line `getUserMedia` test Activity — and watch [issue #363](https://github.com/discord/embedded-app-sdk/issues/363) in case Discord ever ships a mic bridge.
2. **MIMIC's real Godot build inside the `discordsays.com` sandbox** — single-threaded audio playback timing and performance is the stress case ([template](https://github.com/kuylar/discord-embedded-godot)).
3. **itch.io iframe mic permission** — empirically fine (voice-game category exists) but unverified in the docs; 10-minute test upload, include iOS Safari.
4. **Phone codec variance** — iOS Safari records AAC/MP4, Android records WebM/Opus; normalize server-side (see [godot-voice-tech.md](godot-voice-tech.md) §4's transcode-to-Vorbis pattern).
5. **Serving a Godot wasm through Discord's URL mappings** with correct compression headers + `patchUrlMappings` interplay — measure real load time in-client; slow/mobile-broken Activities fail verification.
