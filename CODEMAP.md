# CODEMAP — AntiKnight (main, ab0b509 alapján, 2026-12-29)

Csak célzott olvasáshoz. Sorok = fájlméret a mainen.

## Index — csak a feladatodhoz tartozó szakaszt olvasd el
- Belépés (fő jelenet, inputok, scene-váz) → „Belépés"
- Játéklogika (game, generátor, player, enemy, csapdák) → „Játéklogika"
- Kamera, vezérlés, megjelenés → „Kamera, vezérlés, megjelenés"
- Tesztek és CI → „Tesztek és CI"
- #9 nyitott feladatok → „Nyitott #9-feladatok"
- Assetek (régi bázis, contract) → ASSET_CONTRACT.md és HANDOFF.md „Asset-állás"

## Belépés
- `project.godot` — fő jelenet: `scenes/title.tscn`; renderer: mobile;
  inputok: move_forward/back/left/right (WASD), jump (Space), attack (J), block (K).
- `scenes/title.tscn` (12) + `scripts/title.gd` (117) — címképernyő, Continue/Start,
  pályaválasztó panel, nehézségváltás; mentés: `user://reverse_platformer_progress.cfg`.
- `scenes/main.tscn` (243) — Stage 1 jelenetváza (Ground/Player/Enemy placeholder node-ok,
  UI, Goal, Checkpoint). `scenes/stage2..10.tscn` (egyenként 244) — ugyanez a váz
  stage-számmal; a tényleges pályát a StageGenerator építi rá futás közben.

## Játéklogika
- `scripts/game.gd` (481) — központi Node3D: pályabetöltés/váltás (`_stage_path`,
  `_is_stage_unlocked`, `_unlock_stage`), nehézség (`_load_difficulty`, `_apply_difficulty`),
  HUD/státusz, checkpoint/goal/trap események, játékos- és ellenfél-jelzések bekötése.
- `scripts/progress.gd` — a mentés egyetlen helye (útvonal, betöltés/mentés, csillag-szabályok, `par_time` időcél); `scripts/stage_result.gd` — pálya végi összesítő (a gombokat a `game.gd` `_layout_result` rendezi). Teszt: `tests/progress_smoke.gd`.
- `scripts/save_slots.gd` — kézi mentőhelyek (1–3, `antiknight_save_<n>.cfg`): `info`, `keep`, `restore`; időbélyeg: `progress.gd` `write` (`saved_at`). Lap: `scripts/save_page.gd`, gomb: `title.gd` `save_button`. Teszt: `tests/saves_smoke.gd`.
- `scripts/daily.gd` — napi kihívás: dátumból pálya és mag (`start`, `stop`, `active`); mentés `progress.gd` `record_daily`; lap `scripts/daily_page.gd`, érem `scripts/daily_medal.gd`. Teszt: `tests/daily_smoke.gd`.
- `scripts/score.gd` — pontszám és ütéssor a HUD-on (`hit`, `gain`, `hurt`, `finish`); legjobb: `progress.gd` `record_score`. Teszt: `tests/score_smoke.gd`.
- `scripts/missions.gd` — pályánként 3 küldetés (`TABLE`, `text`, `met`), a célnál `progress.gd` `record_missions`; csapdasebzés: `player.take_trap_damage`. Teszt: `tests/missions_smoke.gd`.
- `scripts/upgrades.gd` — KOVÁCSMŰHELY lap a főmenüből és `apply(player)` (napiban nem); pont/ár/vásárlás a `progress.gd`-ben (`points`, `buy`, `refund`). Teszt: `tests/upgrades_smoke.gd`.
- `scripts/endless.gd` + `endless_result.gd` — VÉGTELEN mód: statikus futásállapot, szakaszonként új pályajelenet (`stage_of`), `harden` (több őr/csapda), rekord `progress.gd` `record_endless` (kulcs `endless`). Teszt: `tests/endless_smoke.gd`.
- `scripts/pause_panel.gd` — szünetlap (folytatás, újra, pályák, főmenü); a két kis HUD-gomb: `game.gd` `_menu_button`. Rejtett szakadék elleni teszt: `tests/gap_sight_smoke.gd`.
- Nyelv (hu/en): `assets/text/words.csv` (`keys,hu,en`; a kulcs a magyar szöveg), kódban `tr()` / statikusban `TranslationServer.translate`; választás: `title.gd` gomb, mentés `progress.gd` `language`. CSV-módosítás után import, a `.translation` fájlok is commitolandók. Teszt: `tests/language_smoke.gd`.
- `scripts/stage_generator.gd` (245) — a pályaépítő. `STAGES` konstans: 10 authored recept
  (név, szélesség, gap-ek, színek, ellenfél-elhelyezés [típus, x, z]).
  `build(game, number)`: padló/gap/híd építés, `_layout` (pályánkénti egyedi akadályok),
  `_checkpoint`, `_scenery`, `_enemy`, nehézségtől függő plusz ellenfél/csapda.
  A pálya hossza jelenleg fix ~45 m (z: −15…45) — a #9 szerinti 700–1300 m itt NINCS kész.
- `scripts/stage_two.gd` (72) — Stage 2 speciális építőelemei (a game.gd preloadolja).
- `scripts/player.gd` (298) — CharacterBody3D: mozgás (pályán 4,2 m/s: `SIDE_SPEED`, ugrás `SIDE_JUMP`, `LEAP_CARRY`), attack
  (`attack_range` 3,7), block, HP 170/140/100 nehézség szerint, jelzések: hp_changed, died,
  attack_performed, damage_taken; touch API: `set_touch_action`, `set_touch_axis`;
  vizuál: `_build_character_visual` (Art-primitívekből).
- `scripts/enemy.gd` (238) — CharacterBody3D AI: aggro 22, attack_range 1.7, cd 0.9;
  archetípusok a `_configure_archetype`-ban: guard, scout, brute, archer, captain
  (eltérő HP/sebesség/sebzés/páncél-logika); `take_damage`, `defeated` jelzés;
  archer a `projectile.gd`-t (38) használja.
- `tools/blender/knight_kit.py` + `build_{hero,enemies,traps}.py` — a hős, az ellenfelek és a csapdák modelljei scriptből (bpy), sütött textúrával.
- `scripts/side_world_light.gd` — a 3D nézet pályánkénti fénye (nap, pára, szikrák). `scripts/side_daylight.gd` — a 2D nézet vándorló napja, árnyékai, napszakszíne. `scripts/side_upright.gd` — az álló 2D kép alja (föld a pálya alatt).
- `scripts/stage_hazard.gd` — Area3D csapdák fázisidőzítéssel (spikes, saw, fire). A keretet és a talpat (`SOCKET`) `painted_frame/rim.gdshader` a járda kövével vonja be.
- `scripts/moving_platform.gd` (14) — AnimatableBody3D, travel/period exportok.

## Kamera, vezérlés, megjelenés
- `scripts/side_stage_one.gd` — az 1. pálya oldalnézeti útja (`course_seed`, `keep_course`: vereség után ugyanaz a pálya); `side_course.gd` magból és nehézségből rakja össze (PIECES, ENDS, `compose`); a hátteret `parallax_backdrop.gd` keveri (COURSE_TURNS: hol tükrözhető a kép; `_course_gates`: Muse várkapui a festett tornyok közé; `_course_border`: virágos előtér); `side_terrace.gd` a járda (3D modulok + festett homlokzat), `side_sample_art.gd` a festett díszlet (PROPS, FACE), `side_paint.gd` a festett lapok (`run`, `pit`, `card`, `block`, `water`, `flame`; képek: `assets/backgrounds/side_stage01/`, készíti `tools/build_side_paint.py` ebből: `art/references/chucky-2d/1-palya/`; a Muse-képeket — szökőkút, oroszlán, várkapu stb. — `tools/build_muse_props.py` ebből: `art/references/muse-2d/1-palya/`. A `build_side_paint.py` előbb kiüríti a mappát, ezért utána a Muse-eszközt is futtatni kell).
- `scripts/upper_way.gd` — a pálya második útja: 2D-ben egyirányú platformok, 3D-ben szilárd teraszok és tömör lépcsők (16-os ütközési réteg, csak a hősnek), 2D rajz (`draw_part`, PICTURES: ide jön a `p01_fel_*` kép), 3D terasz a +X szélen (`side_world_scene3d._terrace`), fenti íjászok és tárgyak; a láncot `upper_course.gd` sorsolja (`course["upper"]`). Teszt: `tests/upper_way_smoke.gd` (1.), `upper_worlds_smoke.gd` (2–10.).
- `scripts/gimmick_plan.gd` — hová kerül pályánkénti fogás (kapu, széllökés, jég, oszlop, malom, fáklya, omló híd, bokor, trebuchet); `gimmicks.gd` — gazdája, sötétség/köd fátyla (`gimmick_veil.gdshader`); `gimmick.gd` — egy darab működése; `gimmick_art.gd` — képei (`assets/gimmicks/`, `gimmick_card.gdshaderinc`). Teszt: `tests/gimmicks_smoke.gd -- <pálya> level=<0-2>`.
- `scripts/secrets.gd` — titkok (2, Nehézen 3): repedt fal (csak 2D), kar (csak 3D), kövek a felső út végén (csak 3D); összesítő: `stage_result.gd`. Teszt: `tests/secrets_smoke.gd -- <pályák>`.
- `scripts/captain.gd` — kapitányok (stílus, mozdulatok, szakaszok); `captain_arena.gd` tér és csapda, `captain_gate.gd` zárt kapu, `captain_bar.gd` életcsík. Teszt: `captains_smoke stage=n level=k`; a többi tesztben `captain_fall.gd` dönti le.
- `scripts/ability_way.gd` — képességgel elérhető utak; a tanulás: `progress.gd` `TEACHES`. Teszt: `abilities_smoke`.
- `scripts/keepsakes.gd` — arany liliomok (3/4/5) és naplóoldal elhelyezése; `pickup.gd` `lily`/`page`, mentés `progress.gd` `keep`; köpenyek 10/20 liliomnál (`hero_cape_1/2.png`, `tools/build_capes.gd`). `scripts/journal.gd` — napló a főmenüből. Teszt: `tests/keepsakes_smoke.gd`.
- `scripts/side_world_stage.gd` — a 2–10. pálya oldalnézeti útja (ütközők, csapdák, kompok, zászlók); `side_worlds.gd` pályánkénti hossz/keverés/ellenfelek, nehézségi szorzók (LENGTHS, CROWDS); `side_world_course.gd` magból rakja össze (PIECES, `compose`); `side_world_paint.gd` festett képek, `side_world_dressing.gd` díszlet, `side_world_backdrop.gd` háttérrétegek; `side_world_data.gd` generált (`tools/build_side_worlds.py`). A Muse-képek (8 tárgy, `scene`, `border` pályánként; `WORLDS[n].muse`) forrása `art/references/muse-2d/N-palya/`, készíti `tools/build_muse_props.py`. Teszt: `tests/side_worlds_smoke.gd` (`-- 2 3` = csak ezek a pályák).
- `scripts/side_world_scene3d.gd` — a 3D nézet díszlete mind a 10 pályán (`_ground`, `_kerb`, `_wings`, `_growth`, `liquid`, `block`); a 2D képeit süti egyszerű felületekre; csak a `layers` 2-n látszik. A cél mögötti kapu pályánként más (`GATES`, `gateway`). Árnyalók: `assets/materials/painted_*.gdshader`. Az 1. pálya képeit `tools/cut_stage1_scene.py`, a talajt `paint_ground_tiles.py`, az aljnövényzetet `cut_undergrowth.py` készíti. `_tufts` a fűcsomókat a `TRIANGLES` maradékából szórja; `land_at(z)` a füves talaj magassága; talaj: `painted_land.gdshader` (`side_common/ground_*`, `ground_cover`, `tufts_*`).
- `scripts/side_world_court.gd` — a 3D pálya széle: várfal, ágyásfal, nagy fák, zászlók, indák; pályánkénti színek és méretek a `LOOKS` táblázatban. Hívja: `side_world_scene3d.gd`. Járda képe: `side_common/paving`, a 3., 5., 7., 8., 9. pályán saját `side_stage<nn>/paving` (`OWN_PAVING`), domborzata `paving_form` (R/G lejtés, B magasság, A lágyított magasság), árnyalója `painted_paving.gdshader`.
- 3D látkép az út végén: `side_stage<nn>/latkep.webp`, méret és irány a `LANDMARKS` táblázatban, csak 3D-s magas tárgyak a `TALL_ONES`-ban (mindkettő `side_world_scene3d.gd`); a járdát a `flagstones()` és a `tread()` adja, az omló híd ugyanebből készül (`gimmick_art.paved`).
- Képhiba-tesztek a build előtt: `tests/scene_quality_smoke.gd` (szerkezet, fej nélkül), `tests/scene_look_preview.gd` (kész kép: fekete/kiégett oldal, üres talaj, kevés szín).
- `scripts/side_terrain.gd` — közös lépcső/lejtő-illesztés 2D-nek és 3D-nek (`joint`, `rows`, `cuts`, `path_at`).
- `scripts/sound.gd` — minden hang (zene, háttérzaj, effekt, ki/be), a gyökér alatt él; `scripts/stage_sound.gd` — a pálya figyelője (pálya → zene/lépéshang táblázat). Hanganyag: `tools/build_sounds.py` → `assets/audio/`. Teszt: `tests/sound_smoke.gd`.
- `scripts/picture_quality.gd` — képminőség-fokozatok nézetenként (`STEPS`: felbontás, élsimítás, ragyogás, árnyék), telefonon mér és lép, `user://picture.cfg`; `scripts/frame_meter.gd` — FPS-kijelző, csak a `tester` jelzésű exportban. Teszt: `tests/picture_smoke.gd`.
- `scripts/warm_up.gd` — induláskor pöttyméretben kirajzol minden később megjelenő anyagot, hogy ne akadjon; `scripts/self_test.gd` — önteszt a főmenüből (csak `tester` export), `user://selftest.txt`. Teszt: `tests/self_test_smoke.gd`.
- `scripts/pickup.gd` — felvehető tárgyak (4 fajta, `player.grant`), kijelzés: `boon_bar.gd`; képek: `tools/paint_pickups.py`. Teszt: `tests/pickup_smoke.gd`.
- `scripts/stride.gd` lépésciklus, `scripts/slash_arc.gd` az ütés íve.
- `scripts/camera_rig.gd` — két nézet, fekvő és álló méretek (`TRAIL`, `LEAD`, `TALL_*`; más szinten `OFF_*`: az aktuális szint marad középen) (hátulról / oldal), `toggle_view`, C billentyű.
- `scripts/virtual_joystick.gd` (82) — touch joystick (changed jelzés, axis).
- `scripts/art.gd` (141) — procedurális vizuál-segéd: anyagok és primitív-alapú
  karakter/környezet építőelemek. A végleges assetek (.glb) ide illeszkednek majd,
  az ASSET_CONTRACT.md rögzíti a neveket/méreteket.

## Tesztek és CI
- `tests/stage_smoke.gd` (154) — 10 pálya × 3 nehézség: HP-értékek, checkpoint,
  külső ütközők, ellenfélszám-változás nehézség szerint, joystick, pit-recovery,
  pályaválasztó-szünet. Új mechanika → ide bővíts.
- `tests/preview_capture.gd` (23) — CI képernyőképekhez.
- `tests/side_worlds_smoke.gd` — 2–10. pálya végigjárva: `-- <pálya> level=<0|1|2>`.
- `.github/workflows/android-build.yml` — „Build and test”: `prepare` (cache) után
  párhuzamosan tesztek (3 csoport), képek, debug APK, és titkok megléte esetén
  aláírt AAB + APK. Lépései: `.github/actions/godot/`, `.github/scripts/`.
  Futtatás a `main` ágon, PR-en vagy kézzel; Playre nem tölt fel.
- `export_presets.cfg` — `Android Debug` (.preview csomag, `tester` jelzés, release-ként exportálva), `Android Release` (APK),
  `Android Play` (AAB). Verzió: itt és a `project.godot`-ban.
- `store/play/` — Google Play csomag: szövegek, képek, válaszok, lépések.

## Nyitott #9-feladatok (nincs kész)
Runtime segment builder hosszú pályákhoz, Stage 1 700–800 m blockout,
encounter director, segment streaming, Stage 1 végleges asset-kit,
Android telefonos teljesítménypróba. (A `godot/generator-rebuild` ágon terv és
stage-definíciók vannak; az Unreal-ág (#7) elvetett irány.)
