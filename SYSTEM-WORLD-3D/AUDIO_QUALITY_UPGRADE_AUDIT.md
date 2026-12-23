# SYSTEM WORLD — Modern Audio Production Audit
Date: 2026-12-22
Branch: feature/system-world-full-3d-interface
Status: audit and acceptance criteria; not a claim that audio production is complete.

## Creative direction (approved)
All game audio must meet a contemporary, premium, cinematic 3D-game standard. Do not introduce retro arcade bleeps, generic stock loops, thin synthetic button tones, low-quality compressed effects, or placeholder silence as final assets.

The standard applies to every category:
- UI: tactile, restrained, layered button feedback; distinct hover/focus, confirm, back, error, notification and menu transitions.
- Program opening: original logo reveal, sub-bass/energy build, cinematic impacts, scene-synchronized transitions and a clean end sting.
- World-entry dream sequence: atmospheric sound design, spatial transitions, wake-up/alarm and morning ambience.
- Character performance: natural expressive dialogue, breath, exertion, pain, cloth/armor movement and distinct character identities. Dialogue must support Arabic, including Iraqi Arabic where lines are authored for it.
- Movement: material-specific footsteps and movement for grass, soil, sand, stone, concrete, wood, metal, snow and shallow water; jump, land, climb, swim and underwater.
- Combat: modern weapon handling, sword contact, blocks, dodges, impacts, abilities, Nen/energy, explosions, bosses and creature attacks.
- Creatures: individual creature/dragon vocal identities, movement, wings, breathing, attack, hurt and defeat.
- Environments: distinct Modern, Historical, Fantasy and Greed Island identities; city, market, interior, nature, water, wildlife, weather and day/night layers.
- Missions and world interaction: accept/update/complete/fail, rewards, discoveries, gates, loot, map and interaction feedback.
- Spatial mix: 3D positioning, distance attenuation, occlusion/reverb where appropriate, indoor/outdoor transitions, underwater filtering, dialogue priority and music ducking.
- Accessibility and mobile: independent category levels, mute, subtitle/visual cues, reduced intensity, safe peak levels and Android memory/voice limits.

## Repository inventory at the 2026-12-22 PR #61 checkpoint
Inspected recursively from commit b74547e159f248a0b616bb98aec65a15beb0bb34.

### Confirmed actual audio file
- SYSTEM-WORLD-3D/assets/audio/ui/SYSTEM_button_click.wav (9,304 bytes).

### Documentation-only audio folders
README files exist under:
- assets/audio/ambient/
- assets/audio/animals/ and animals/birds/
- assets/audio/cinematics/
- assets/audio/combat/
- assets/audio/monsters/
- assets/audio/music/
- assets/audio/ui/
- assets/audio/voices/
- assets/audio/weather/

No other audio media files were present under SYSTEM-WORLD-3D/assets/audio at this checkpoint. Folder/readme presence is not evidence of recorded audio.

### Existing implementation and gaps
- SYSTEM-WORLD-3D/scripts/audio_manager.gd is the active 3D manager and references many OGG paths that are not present in the inspected audio asset tree.
- Its category mapping currently routes combat to the Music bus; this must be corrected and checked against actual mixer buses.
- The active manager has no complete generated-asset manifest, no comprehensive asset validation report, and no demonstrated full category settings/accessibility coverage.
- SYSTEM-WORLD-3D/scripts/audio_event_router.gd auto-connects BaseButton.pressed. Audit for duplicate/manual event playback and event coverage before changing connection behavior.
- SYSTEM-WORLD-3D/scripts/audio_spatial_emitter.gd provides a basic positional emitter; verify real scene use, occlusion/reverb and mobile source limits.
- SYSTEM-WORLD-3D/scripts/audio_weather_controller.gd provides weather loops/timer logic but no assigned weather media was found in the inspected asset folder.
- Legacy SYSTEM-WORLD/scripts/audio_manager.gd synthesizes simple sine-tone UI cues and references additional audio paths. These tones are not an acceptable final premium UI sound design; preserve legacy code until compatibility and call sites are audited.
- CINEMATIC_INTRO_AUDIO_PLAN.md explicitly describes a plan; it records that original music, effects and final mix have not yet been produced.

## Production and replacement rules
1. Preserve every existing source file and original recording.
2. New assets must be original or properly licensed; record source, license, restrictions, format, sample rate, duration, loop status, category and intended event in an asset register.
3. Generate and audition category-specific assets; do not reuse one generic effect for unrelated events.
4. Prefer clean high-quality source masters; create mobile-optimized delivery encodes only after mastering.
5. Use seamless loops for ambience; one-shots must have clean starts/ends and no clipping.
6. Never mark a path complete until the file exists, imports in Godot, plays in the intended event and passes Android checks.
7. Replace an older effect only after its new counterpart is integrated and verified. Do not delete the old source.
8. Do not label audio complete based only on a successful APK build.

## Required verification gates
- Asset audit: every referenced path resolves; report missing, unused and duplicate assets.
- Godot: project import, no audio script parse errors, bus names valid, event routing verified, no duplicate button cues.
- Runtime: opening, UI, character, dialogue, movement, combat, creatures, weather and each world are actually audible and correctly mixed.
- Android: memory/source limits, no crackles/dropouts, acceptable latency and balanced phone-speaker/headphone playback.
- Device: visual/gameplay and audio test on HONOR 50 remains pending until performed.

## Cost and licensing
Model discovery and planning do not create audio files. Do not submit paid generation jobs or incur external charges without explicit cost approval. Do not use copyrighted game audio or unlicensed music.
