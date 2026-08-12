# MIMIC — First-Launch Research: Content & Multiplayer

*Research pack compiled 2026-08-12 for the MIMIC voice-mimicry party game (players hear a prompt clip, imitate it, everyone votes). It answers the two launch blockers: **what content can the game legally ship with**, and **how do rooms + remote microphones actually work**, from this week's playtest to a published game. Sources are linked throughout; licensing sections are research, not legal advice.*

## The short version

**Content ([full doc](content-licensing.md)):**
- Licensing the movie clips/trailers in the prototype is a dead end at indie scale (~$50k–500k+ for 100 studio clips), there is **no Twitch/Amazon/MGM program** that licenses their catalog to indie games (Watch Parties died April 2024), and copyrighted clips would also make the game un-streamable under Twitch's DMCA regime — which for a party game kills the main growth channel.
- The shippable recipe: **(1) commissioned original clips** you own outright (~$1k–8k per 100 from voice actors), **(2) text-prompt rounds** — movie titles and short famous lines as *displayed text* are not copyrightable, so "perform this line" needs zero licenses (the Jackbox/Heads Up! model), **(3) real vintage clips from genuinely free pools**: 1930-and-earlier films (2026's class includes *All Quiet on the Western Front* and *Animal Crackers*), famous non-renewal films (*Night of the Living Dead*, *His Girl Friday*, *Charade*…), NASA/presidential/civil-defense audio (US government works have no copyright), and the gleefully melodramatic Prelinger ephemeral-film archives.
- The tempting-but-lawyer-first pools: **pre-1964 theatrical trailers** (industry treats them as PD even for copyrighted films — strong position, no definitive court blessing) and **old-time radio** (recordings aren't cleanly PD until the 2030s+; the clean play is re-recording the PD *scripts*).

**Multiplayer & platforms ([platforms doc](platforms-and-multiplayer.md), [engine doc](godot-voice-tech.md)):**
- The Discord dream is real and free: the "NYT Wordle on Discord" experience is a **Discord Activity** — a web app in an iframe, and Godot exports to web. **But Activities cannot capture microphones** (confirmed: the iframe lacks the mic permission, and Discord never exposes voice-channel audio).
- The answer is the architecture the genre already uses: **phones are the microphones.** Players open a room-code page on their phone; the browser records the imitation (~30 KB per clip) and uploads it; the shared screen (Discord Activity, Steam build, or a streamer's screenshare) plays it back for voting. Jackbox shipped exactly this in **Party Pack 11's *Hear Say*** (Oct 2025) — proof it works at commercial scale, and the competitor to study.
- **MIMIC is record-then-upload, not live voice chat** — players already talk over Discord. That deletes the hard problems (WebRTC, TURN servers, realtime mixing). Clips travel over plain HTTPS to a tiny server (Cloudflare's free tier covers a 50-tester beta at **$0/month**); only room codes and votes go over the game connection.
- Playtest path: **this week** — game on your PC, friends on Discord screenshare, phones through a free Cloudflare Tunnel. Then a password-protected itch.io web build, then a private (unverified) Discord Activity with up to 50 named testers. Steam ($100) when it's time to sell. Twitch is a crowd-voting *feature* (Extensions), not a host.

## What to do next

1. **Start the provenance manifest now** — tag every prototype clip `PROTOTYPE-UNCLEARED` with source URL, so swapping to cleared content later is a filter, not archaeology ([template](content-licensing.md#7-content-pipeline-hygiene-start-this-now-while-its-a-prototype)).
2. **Build the phone mic-controller page first** (room code → `getUserMedia` → `MediaRecorder` → upload). Every platform path reuses it, and it sidesteps Godot's web-mic bugs entirely.
3. **Run the $0 remote playtest**: local game + room server, Cloudflare Tunnel, Discord screenshare, friends' phones.
4. **Prototype a text-prompt round type** (50 titles/famous lines) — if it's fun, the licensing problem shrinks dramatically.
5. **Cut a 10-clip "cleared pack"** (Prelinger ad, *His Girl Friday* exchange, NASA comms, *Duck and Cover*…) and playtest it against the licensed prototype content — measure the fun gap before spending anything.
6. **Verify the two platform facts hands-on** (~1 hour): a `getUserMedia` test page on itch.io (include iOS Safari), and a throwaway Discord Activity to re-confirm the mic block on current clients.
7. **Commission a pilot batch** of ~20 original clips (~$200–500, full buyout in writing) from 2–3 voice actors doing genre pastiches.
8. **Graduate the backend** to Cloudflare Workers + Durable Objects + R2 when the local-host setup chafes.
9. **Book one lawyer session** before launch on the [five flagged items](content-licensing.md#9-the-lawyer-checklist) — especially if the trailer pack matters to you.
10. **Play *Hear Say*** (Jackbox Party Pack 11) with the group — know exactly where MIMIC's movie-mimicry angle differentiates.

## The docs

| Doc | Covers |
|---|---|
| [content-licensing.md](content-licensing.md) | Why studio clips are out; the Twitch/Amazon/MGM answer; every free content pool with per-title status (PD films, trailers doctrine, old-time radio, government works, Creative Commons); commissioning costs; the license-free text-prompt pivot; right-of-publicity guardrails; launch pack plan; lawyer checklist |
| [platforms-and-multiplayer.md](platforms-and-multiplayer.md) | Discord Activities end-to-end (SDK, proxy, testing, verification, 85/15 monetization, the mic block); phones-as-mics precedents (Hear Say, AirConsole); ranked playtest paths; platform table (Steam/RPT truth, itch, mobile, consoles); Twitch's real role; backend free-tier math |
| [godot-voice-tech.md](godot-voice-tech.md) | Godot 4.7 mic capture APIs and settings; web-export status and bugs (with issue links); the blob rule (clips over HTTP, never over the peer); clip-size math; plugin triage (twovoip et al.); Nakama/Supabase/EOS/GodotSteam; recommended desktop-playtest and web/Discord stacks |
