# MIMIC — Handoff Prompts for New Claude Code Sessions

*Each prompt below is self-contained and scoped to one work stream from the research pack in this directory. Paste one prompt per new session. Before spawning sessions, either merge PR #3 (so `docs/mimic/` is on `master`) or leave the prompts' fetch-fallback to grab the files from the `claude/mimic-licensing-multiplayer-v0xqzb` branch. Adjust repo names/paths for wherever the MIMIC game project actually lives — the prompts flag which repo they expect.*

**Suggested order & dependencies:**
- **A1 first** — the phone mic page + room server is reused by A2, A4, and every platform build.
- **B1 early** — the provenance manifest gets more painful to retrofit every week.
- **A2, B2, B3 next**, in parallel — playable desktop build + the two content experiments (cleared clips vs. text prompts) that tell you where the fun is.
- **A4, B4** after those results; **A3, B5, B6, C1** whenever.

---

## Track A — Build

### A1. Phone mic controller page + minimal room server

```
You're building the keystone component of MIMIC, a voice-mimicry party game (shared Godot screen + phones as microphones): the phone "controller" web page and a minimal room server. The research behind this is in fredthesled/awesome-godot under docs/mimic/ (on master if PR #3 is merged, else on branch claude/mimic-licensing-multiplayer-v0xqzb) — read platforms-and-multiplayer.md §3/§5 and godot-voice-tech.md §4/§6 first; fetch them from GitHub if they're not in this repo. Decisions there are settled: record-then-upload (no realtime voice), clips travel over HTTPS (never over game netcode), the server normalizes audio to Ogg Vorbis mono ~48 kbps.

Build:
1. A static phone page (plain HTML/JS, dependency-light): enter room code + name → join via WebSocket → when the round starts, request mic (getUserMedia), record 5–15 s with MediaRecorder, let the player review/re-record, then POST the blob; also a simple voting UI stub. Include a mic-level meter and a big record button. Must work on iOS Safari (records AAC/MP4) and Android Chrome (WebM/Opus).
2. A minimal Node.js room server: room codes, lobby membership, round state, vote tallies over WebSocket; clip upload (raw-body POST) + download endpoints; ffmpeg transcode of every upload to .ogg (libvorbis, mono, ~48 kbps — never libopus, the Godot host can't decode Opus); clips kept in tmp and deleted when the round ends.
3. A README covering: local run; exposing it with a free Cloudflare Tunnel (cloudflared) so phones get the HTTPS that mic permission requires; and a 5-minute two-phone test script.

Done when two real phones (one iOS, one Android) can join a room, record, and the server serves back normalized .ogg files. Keep it small — this exact page gets reused by the itch build, the Steam build, and the Discord Activity later.
```

### A2. Godot desktop playtest build

```
You're working in the MIMIC game repo (a Godot 4 voice-mimicry party game: hear a prompt clip → players imitate it → group votes). Goal: the desktop playtest build for remote friends. The research pack is in fredthesled/awesome-godot under docs/mimic/ — read godot-voice-tech.md fully before coding (fetch from GitHub if not present here). Its decisions are settled: never send audio blobs over the multiplayer peer (64 KB buffers fail silently — clips go over HTTP); desktop capture uses AudioStreamMicrophone + AudioEffectRecord; playback of server-normalized clips uses AudioStreamOggVorbis.load_from_buffer().

Explore the existing project first, then implement:
1. Project settings: audio/driver/enable_input = true.
2. A lobby mic-check screen: level meter + "record & hear yourself" confirmation (Godot bug #69755 makes silent-mic failures common — every player verifies before round 1).
3. Recording: a "Record" bus with AudioEffectRecord — mono 22.05 kHz, FORMAT_IMA_ADPCM (~110 KB per 10 s), with re-record option.
4. Networking: ENetMultiplayerPeer, host-is-server, for lobby/round/vote messages only.
5. Clip exchange: HTTPRequest POST/GET against the MIMIC room server (see the phone-controller task), or a bundled ~30-line local HTTP endpoint if that doesn't exist yet — clip IDs over ENet, bytes over HTTP.
6. The round loop: prompt playback → record window → sequential playback for voting → scoreboard.

Do NOT add: WebRTC, Opus/twovoip, Nakama, Steam — all deliberately deferred. Done when two Godot instances on one LAN play a full round end-to-end, and the README documents the remote-friends path (port-forward, or Tailscale, or the phone-controller flow via Cloudflare Tunnel).
```

### A3. Production room server on Cloudflare

```
You're building MIMIC's production room backend on Cloudflare (party game: room codes, lobby state, votes, short audio clip storage; scale target ~50 concurrent beta testers at ~$0/month). Research: fredthesled/awesome-godot docs/mimic/platforms-and-multiplayer.md §8 (fetch from GitHub if absent). Settled: Workers + one Durable Object per room (WebSocket hibernation) + R2 for clips.

Implement:
1. A Room Durable Object: join/leave, round state machine, vote tallies, hibernation-compatible WebSocket handlers.
2. Clip flow: upload endpoint → R2 → download URLs. Known wrinkle to resolve and document: Workers can't run ffmpeg, so audio normalization (browser WebM/Opus + iOS AAC → Ogg Vorbis for the Godot host) must live elsewhere — evaluate (a) a tiny transcode sidecar (container/VM), (b) transcoding on the Godot host via a bundled ffmpeg, or (c) storing originals and making clients handle both formats. Pick one, justify it in the README.
3. Room-code allocation, TTL cleanup (delete R2 objects when rounds end), basic rate limiting.
4. Wrangler config, deploy instructions, and a wrangler-dev local path the phone page and Godot client can hit.

Done when the existing phone controller page works against the deployed Worker with only a base-URL change, and the README shows the free-tier cost math at 50 concurrent users.
```

### A4. Web export validation: itch.io + Discord Activity spike

```
You're validating MIMIC's web-platform path (Godot 4 party game). Research pack: fredthesled/awesome-godot docs/mimic/ — read platforms-and-multiplayer.md (§1, §2, §4, §9) and godot-voice-tech.md §2 first (fetch from GitHub if absent). Settled facts to verify hands-on, not re-litigate: single-threaded web export (Thread Support OFF) is mandatory for Discord and right for itch; the Discord Activity iframe denies getUserMedia (embedded-app-sdk issue #363) so phones do mic capture; all Activity traffic must route through <application_id>.discordsays.com URL mappings.

Phase 1 — itch.io: produce the single-threaded web export preset (Compatibility renderer, GDExtensions off); upload to a password-protected itch page along with a 20-line getUserMedia test page; record results on desktop Chrome/Firefox + iOS Safari + Android Chrome (expect the game to run and in-page mic to work on itch — confirm rather than assume).
Phase 2 — Discord: create a Discord app with Activities enabled; ship the same getUserMedia test as an unverified Activity to re-confirm the mic block on current desktop AND mobile clients; then wrap the Godot web build using kuylar/discord-embedded-godot (Godot 4 branch) or the Robo.js Godot template; register URL mappings for the room server; wire openExternalLink to bounce players to the phone controller page; measure real in-client load time (brotli-compress; run a Godot build-profile minification pass if the wasm exceeds ~15 MB).

Deliverable: a findings write-up committed to the repo (what worked, exact export settings, load times, screenshots) plus the working test Activity in a <25-member server with App Testers added. This is a spike — evidence over polish.
```

---

## Track B — Content

### B1. Provenance manifest + pipeline tooling

```
You're building MIMIC's content-provenance pipeline (voice-mimicry game; every prompt clip must carry its rights basis so uncleared prototype content can never leak into a shipped build). Research: fredthesled/awesome-godot docs/mimic/content-licensing.md §7 (fetch from GitHub if absent) — its manifest schema is the starting point. Work in the MIMIC game/content repo.

Build:
1. content/manifest.json schema + docs: id, title, source_url, rights_basis (PD-age | PD-nonrenewal | PD-nonotice | PD-govt | CC-BY | CC0 | commissioned-buyout | licensed | PROTOTYPE-UNCLEARED), proof, music_present, attribution_text, cleared_for_ship.
2. A validator script (CI-runnable): schema check, plus hard failure if any PROTOTYPE-UNCLEARED or cleared_for_ship=false clip is referenced by a shippable pack definition.
3. Retro-tag every existing prototype clip as PROTOTYPE-UNCLEARED with its source URL.
4. An attribution-screen generator emitting the in-game credits list from all CC-BY rows.
5. A docs/rights/ convention for archived proof (screenshots of CC marks, renewal-search results).

Done when the validator runs green on the tagged manifest and fails loudly on a seeded violation.
```

### B2. Cleared Pack v1 curation

```
You're curating "Cleared Pack v1" for MIMIC — the first 15–25 genuinely shippable prompt clips, to playtest head-to-head against the uncleared prototype content. Read fredthesled/awesome-godot docs/mimic/content-licensing.md (§3, §7, §8) first (fetch from GitHub if absent); its findings are settled — apply the law as researched, don't re-research it.

Target mix (dialogue-forward, 5–20 s moments, avoid music-bearing scenes):
- 6–8 from the Prelinger Archives / ephemeral films (archive.org/details/prelinger — melodramatic ads, classroom films, Duck and Cover): PD dedication / §105 government works.
- 4–6 from non-renewal classics: His Girl Friday, Night of the Living Dead, Charade, House on Haunted Hill, The Stranger (1946), D.O.A. — original B&W prints from the Internet Archive only (no colorized/restored versions).
- 3–4 from the 1930-and-earlier PD classes: Animal Crackers, Anna Christie, All Quiet on the Western Front.
- 2–3 §105 government audio: Apollo mission comms, an official presidential-speech line.

For each clip: locate the best available print, record the exact source URL and timestamp range, draft the manifest row (per content-licensing.md §7) with a proof note (for non-renewal titles, link renewal-search evidence), and mark music_present honestly. Skip anything contested (Plan 9, character-centric cartoon moments, anything whose PD basis you can't document). Deliver: a reviewable markdown table + manifest rows + raw sources organized under content/sources/ (or a download script if files are too large to commit). Quality bar: you'd hand the table to a lawyer without embarrassment.
```

### B3. Text-prompt decks + round design

```
You're writing MIMIC's zero-license round type: text prompts, where the displayed prompt is text and the players' voices are the content. Read fredthesled/awesome-godot docs/mimic/content-licensing.md §5 first (fetch from GitHub if absent) — settled: titles and short famous lines as displayed text are not copyrightable (37 CFR 202.1); keep quotes to one short line; no studio logos/key art; franchise names never in pack titles or marketing.

Write:
1. 150+ prompts as JSON across four decks: "Famous Lines" (one-line quotes, spread from classics to modern), "Pitch It" (real movie title + a twist: "sell Jaws as a rom-com trailer"), "Genre Machine" (no IP at all: "a noir detective orders at a drive-through"), "Trailer Voice" (original trailer-narrator setups).
2. Per-prompt fields: id, deck, text, difficulty, family_safe, notes.
3. A style guide: what makes a prompt performable in 10 seconds (concrete action + strong voice archetype + a twist), with 5 worked good/bad examples.
4. A one-page round-design sketch: timing, scoring, and how voting differs from clip rounds.

Guardrails: quotes one sentence max; no song lyrics (music publishers enforce even short fragments); prompts may reference real titles/people as text but must never instruct players to demean private individuals; tag any deck that names living celebrities for the lawyer-review pile per the research doc.
```

### B4. Original-clip commissioning kit

```
You're preparing MIMIC's original-content commissioning kit — the pilot batch of ~20 commissioned voice clips the game will own outright. Read fredthesled/awesome-godot docs/mimic/content-licensing.md §4 and §5 first (fetch from GitHub if absent) — settled: full written buyout (work-for-hire; all media, worldwide, perpetual, promo included), pilot budget ~$200–500, and never direct actors to impersonate named real people ("gravelly noir detective" yes, "do Jack Nicholson" no).

Produce:
1. 20 recording scripts (5–15 s each) across the genre-pastiche space: noir monologue, 1950s newsreel narrator, epic-trailer voice, soap-opera melodrama, sci-fi captain's log, nature-doc whisper, late-night infomercial. Each script: the line(s), delivery direction, and the "mimicable hook" players will imitate.
2. A casting brief for Fiverr / Casting Call Club: audio spec (48 kHz WAV, mono, dry room), deliverables (raw takes + selects), revision terms.
3. A buyout agreement TEMPLATE clearly marked DRAFT — FOR ATTORNEY REVIEW: work-for-hire with assignment fallback, moral-rights waiver where permitted, promotional-use grant, and a mutual no-AI-voice-cloning clause.
4. A budget sheet: the pilot (2–3 actors × ~7 scripts each) and the 100-clip scale-up, using the researched rate ranges.
5. Pre-filled manifest rows (rights_basis: commissioned-buyout) for the pilot clip IDs.
```

### B5. Trailer-pack counsel dossier

```
You're assembling the attorney-review dossier for MIMIC's possible "Trailer Park" pack — pre-1964 theatrical trailers, which industry practice treats as public domain even when the underlying film is copyrighted (a strong but never appellate-blessed position; a lawyer decides whether this ships). Read fredthesled/awesome-godot docs/mimic/content-licensing.md §3.3 first (fetch from GitHub if absent). This task is research organization, NOT legal advice.

Deliver one document (docs/mimic/trailer-dossier.md or the content-repo equivalent):
1. The doctrine summary with citations, from the research doc plus any primary sources you can verify.
2. A candidate table of 30–50 pre-1964 trailers findable on the Internet Archive or other open sources: film, year, source URL, whether a copyright notice is visible in the trailer itself (actually watch them), trailer-specific narration/music present, a dialogue-richness score for gameplay, and per-title red flags (underlying music, franchise characters, litigious estates).
3. Provenance notes: where a clean print exists; renewal-search links checked.
4. The specific questions for the attorney (doctrine-level vs per-title sign-off; E&O insurance angle).

Prioritize dialogue/narration-heavy trailers of famous films (1940s through early 60s). Mark anything unverifiable as UNVERIFIED rather than asserting or silently dropping it.
```

### B6. Old-time-radio re-record pack prep

```
You're prepping MIMIC's "Radio Drama" pack — re-recorded performances of public-domain old-time-radio SCRIPTS. The original recordings are NOT cleanly usable commercially (post-Music-Modernization-Act terms run to the 2030s–2060s); the scripts mostly are PD. Read fredthesled/awesome-godot docs/mimic/content-licensing.md §3.4 first (fetch from GitHub if absent) — settled exclusions: Gunsmoke/CBS properties, Superman, and the 1938 War of the Worlds (script renewed, estate-controlled).

Deliver:
1. A shortlist of 10–15 candidate scenes from series whose scripts went unrenewed (start from OTRR-certified collections; The Shadow radio scripts and unrenewed anthology episodes are good leads) — each with series, episode, air date, script source, renewal-search note, and the 10–20 s exchange worth re-recording.
2. Adapted recording scripts for those moments (tightened for game length, with period delivery directions).
3. A note per scene on the vocal hook that makes it mimicable.
4. Manifest-row templates (rights_basis: PD script + commissioned-buyout recording).

Hand the recording scripts to the commissioning kit's casting/contract flow rather than duplicating that work here.
```

---

## Track C — Housekeeping

### C1. awesome-godot list corrections

```
Housekeeping in the awesome-godot fork (fredthesled/awesome-godot): the MIMIC research (docs/mimic/godot-voice-tech.md §3 and §7) surfaced list corrections. Make them as a small, upstream-quality PR:
1. The GodotSteam entry links the archived GitHub repo; the project moved to Codeberg (codeberg.org/godotsteam) in July 2026 — verify the current canonical URL and update the entry.
2. Add two-voip-godot-4 ("twovoip", github.com/goatchurchprime/two-voip-godot-4 — Opus/RNNoise voice GDExtension, Godot 4.6+, ships web builds) to the appropriate Godot 4 plugins section, matching the list's entry style and ordering.
3. Check whether other researched entries (e.g., godot-enet-better) warrant re-filing per the list's Godot-3/Godot-4 conventions — follow CONTRIBUTING.md exactly.
Keep the diff minimal and run the repo's link check locally if possible. If contributing upstream to godotengine/awesome-godot, follow their PR process; otherwise open the PR against the fork's master.
```
