# Codex: handoff + lidérc 3D-effekt

Lead chat: **Sol 6.2**. 3D art: **Astra 6.3 High**. Report to Levi in Hungarian, short:
Kész / Folyamatban / Hibás-blokkolt / Következő / Levi döntése kell.

## Handoff

- Game: AntiKnight, Android, Godot 4.7.2, GDScript, Mobile renderer. Repo: `fuloplevente1998/antiknight`.
- Released on `main`: 0.2.3 (code 45), CI green. Next Play code: 46.
- One game, two views: the side view (2D) shows painted cards, the view from behind (3D) shows real models.
  Visibility is by `layers`: 4 = side view only, 2 = 3D view only.
- 33 foes and captains, pickups, the gate, bush and torch are modelled. **The wisp is the only foe still a flat card in 3D.**
- Read first: `AGENTS.md`, `HANDOFF.md`, then only the files named below. Search before you read.
- Start from `claude/eloquent-edison-olh2bd`; work on a new branch `codex/liderc-3d`.
- Do not push to `main`, merge, open a PR, change the version or touch PR #19 unless Levi says so.
- The repo is public: no keys, passwords or private e-mail addresses in commits.
- Do not run `tools/ground_side_props.py` again. Do not weaken or skip a test.

## Who does what

- **Astra 6.3 High:** the look: shader(s) in `assets/materials/`, the effect script `scripts/wisp_flame.gd`, preview pictures.
- **Sol 6.2:** the wiring in `painted_foe.gd` and `warm_up.gd`, `looks.tscn`, tests, HANDOFF, final check.

## Prompt: the wisp in 3D

Build a real-time 3D effect for the foe `wisp` (lidérc), a hovering, living ball of fire. It is an
effect made in code and shaders, not a GLB model. In the side view nothing may change.

**Look**
- Take colours and character from the painted wisp: `assets/foes/` (find the file through `scripts/foe_art.gd`).
- A bright core with a soft, uneven surface; it must look round from every side, not like one flat card.
- 5–7 flame tongues of different length around and above it, licking upward, each on its own beat.
- A few sparks rising from it. A dim halo around it, small enough not to wash out the picture.
- It must stay readable on the bright stage 10, the red forge of stage 5 and the dark swamp of stage 14.
- Original design only; nothing that recalls another company's character.

**How it moves**: use the values `painted_foe.gd` already keeps
- Idle: slow breathing and flicker. Moving: the tongues lean back, against `velocity`.
- `_glow` 0→1 is the 0.9 s warning before it explodes: the core swells to about 1.35×, goes white-hot and
  flickers faster. The player must see this clearly, as this is the cue to run.
- `_flash`: a short white flash when hit. `_fade` 1→0: it shrinks and goes out.
- The explosion itself (`Card.burst(... "ember" ...)`) exists already; keep it.

**Technical frame**
- New `scripts/wisp_flame.gd` with `static func make() -> Node3D`, `look(glow, flash, fade)`,
  `lean(velocity)` and `rest(asleep)`; the last hides it and stops its work, as in `scripts/figure.gd`.
- The wisp's origin is its middle, and it is about 1.15 m tall.
- Meshes on `layers = 2`, no shadows, `physics_interpolation_mode = OFF` (see `Figure.make`).
- At most 600 triangles and 4 draw calls per wisp, no real lights, no GPUParticles, no screen or depth texture reads.
  Keep the see-through layers few: overdraw is what costs on the phone. Reference phone: Samsung SM-A576B, 60 FPS.
- Share meshes and materials between wisps; per-wisp values go through `instance uniform`.
- Mix colours through `assets/materials/painted_ink.gdshaderinc` (`ink`, `dye`, `add`).
  Good starting points: `painted_flame.gdshader` and `painted_spark.gdshader` there.
- GDScript: 4 spaces, explicit types, short English comments.

**Wiring**
- `painted_foe.gd` `_build_visual()`: `_card.layers = 4` is set only when there is a `_kit`; the wisp has none, so set it for the wisp too.
  Otherwise the card and the effect will both show in 3D.
- `painted_foe.gd` `_embody()`: it returns early when `_kit == null`; give the wisp its own branch before that.
  Build the effect when the hero first comes near in 3D, hide it in the side view.
- Leave HP, speed, damage, reach, timing and the card itself unchanged.
- `warm_up.gd` must draw one wisp effect on stages with a wisp (5, 10, 14), so that the first one does not stutter.
- After adding shaders run `godot --headless --path . --script res://tools/collect_looks.gd` and commit `assets/materials/looks.tscn`.

**Checks before you call it done**
- `tests/foes_smoke.gd` with `side=0` and `side=1`. Any `SCRIPT ERROR` or `ERROR:` is a failure, even if it prints OK.
- Pictures from the 3D view: idle, moving, warning at half and full, hit, fading; on stages 5, 10 and 14.
  Add before/after pairs, and one side-view pair that shows no change.
- Report the measured triangles and draw calls per wisp.
- If Godot 4.7.2 or rendering is not available where you work, say so and list what is unchecked. Do not report it as done.
- CI does not start on a branch push. Ask Levi before starting a build.

**Deliver:** commits on `codex/liderc-3d`, pictures in the chat (not in the repo), and an updated `HANDOFF.md`.
