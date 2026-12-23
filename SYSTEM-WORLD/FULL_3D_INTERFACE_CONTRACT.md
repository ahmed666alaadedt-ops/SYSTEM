# SYSTEM WORLD — Full 3D Interface Contract

## Product requirement

SYSTEM WORLD is a fully 3D game, including its in-game interface. The world, player/NPC characters, buildings, portals, combat, camera, menus, interaction prompts, account/social panels, and touch controls must be presented as 3D scene content. Do not treat a 2D CanvasLayer/Control overlay as the final interface.

This contract applies to the canonical `SYSTEM-WORLD/` project only. Preserve existing gameplay managers, signals, save data, Android bridge, character assets, and original artwork. Do not merge to `main` without explicit approval.

## Audit baseline

The canonical `MainScene.tscn` root is `Node3D`, but it currently instantiates these UI scripts as `CanvasLayer` nodes:

- `world_portal_menu.gd`
- `hunter_guild_menu.gd`
- `system_social_chat.gd`
- `system_account_menu.gd`

The mobile controls script also extends `CanvasLayer` and draws touch controls through a `Control` overlay. These are migration targets, not evidence of a completed 3D interface.

## Required 3D presentation

1. Build menus and panels from 3D scene nodes and meshes (for example, `Node3D`, `MeshInstance3D`, `TextMesh`, `Area3D`, and collision shapes).
2. Place interface elements in the game camera/world coordinate space with deliberate depth, scale, lighting, materials, and animation. Avoid flat 2D panels merely relabelled as 3D.
3. Make buttons and selectable elements actual 3D interactables with touch/mouse ray picking and clear hover/press/disabled feedback.
4. Keep text readable at mobile landscape resolution, with responsive spatial layout and safe margins.
5. Rebuild the mobile joystick, attack, skill, dodge, jump, interact, camera, and flight controls as 3D interactive elements while preserving their existing gameplay signals.
6. Keep the 3D interface usable on Android and do not regress the embedded Godot runtime or Android bridge.

## Migration order

- Phase A: establish a reusable spatial UI foundation and migrate the world portal interface as the first end-to-end vertical slice.
- Phase B: migrate Hunter Guild missions, invitation/status and registration flows while preserving their signals and calls from `main.gd`.
- Phase C: migrate account/progression and social/chat interfaces, retaining existing data and event contracts.
- Phase D: migrate mobile touch controls to 3D interactables and validate simultaneous movement/look/action input.
- Phase E: remove obsolete 2D interface implementations only after parity tests prove their functionality is preserved.

## Acceptance gates

- No active game-facing menu or touch-control overlay remains implemented as a 2D `CanvasLayer`/`Control` interface.
- Each menu and control is represented by 3D scene content and can be operated through the intended touch interaction path.
- Existing gameplay signals, progression, account state, chat events, portal rules, and Android bridge behavior remain intact.
- Godot 4.3 import, parse, and headless main-scene launch pass.
- Android host and canonical game APK build successfully.
- Visual and touch operation are explicitly tested on HONOR 50 before claiming device verification.

## Status

This commit records the accepted product contract and audit baseline. It does not claim that the 3D interface has already been implemented or visually verified. The branch is intentionally isolated from `main`.
