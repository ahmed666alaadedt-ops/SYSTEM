# SYSTEM WORLD — Humanoid Animation and Male Base Requirements

This document defines implementation and validation requirements. It does not claim that animations or the additional body bases already exist.

## Shared skeleton contract
- Target skeleton: 163 joints, matching the verified Adam source base.
- Every derived adult, senior, and child base must be checked independently.
- Preserve joint names, hierarchy, rest pose, and skin bindings when deriving compatible variants.
- Do not silently retarget to a different skeleton or report a 163-joint pass based only on a shared rig name.

## Animation set
1. Idle / standing: relaxed breathing, subtle weight shift, natural blink/head micro-motion where facial rig supports it.
2. Walk: grounded foot contacts, alternating arm swing, no foot sliding at contact.
3. Run: faster cadence, clear flight/impact phases, stable pelvis and planted contacts.
4. Talk: body-weight shifts, restrained hand gestures, head turns; facial/lip motion only when a compatible facial rig and audio timing exist.
5. Combat: guarded stance, locomotion in combat stance, light/heavy attack variants, recovery, block, dodge, hit reaction, and return-to-idle.
6. Transitions: idle-to-walk, walk-to-run, run-to-stop, combat enter/exit; avoid abrupt pose snapping.

## Character variants
- Adult male: Adam source base, with final appearance and motion still pending.
- Senior male: separate age-specific body/face proportions and posture; validate its own 163-joint hierarchy and skin weights.
- Child male: separate child proportions and safe age-appropriate motion; validate its own 163-joint hierarchy and skin weights.
- Variants must not be simple scale changes of the adult mesh.

## Quality checks
- No broken joints, mesh collapse, severe clipping, or visible skin-weight tearing.
- Feet remain grounded during planted phases.
- Hands maintain plausible contact with weapons/props.
- Clothing and hair do not visibly penetrate the body during key poses.
- Check normal speed and slowed playback for each clip.
- Check mobile performance and memory after all required clips are loaded.

## Device acceptance
On HONOR 50, verify model visibility, animation playback, transitions, frame pacing, thermal behavior, and memory stability in the actual Android build. CI success alone is not device visual verification.

## Current state
Specification recorded. No animation clips, senior base, child base, in-game visual pass, or HONOR 50 test is claimed complete by this document.
