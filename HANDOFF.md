# HANDOFF — AntiKnight

## Kész

- Ág `codex/liderc-3d`, alap `claude/eloquent-edison-olh2bd` (`99421af`).
- Lidérc: a 3D nézetben gömbölyű izzó mag, hat lángnyelv és szikrák. A mozgás,
  a 0,9 s-os robbanási jelzés, a találat és a kialvás a meglévő állapotból él.
  A 2D nézetben a festett kártya látszik. Az 5., 10. és 14. pálya 3D
  előmelegítése egy effektpéldányt rajzol. Egy lidérc 576 háromszög, 3
  rajzhívás Godot 4.7.2 Mobile alatt. A képpárok a chatben vannak.
- A 3D ugróblokkok hátul és kétoldalt is zártak. A teljes szélességű statikus
  ütköző ugyanott tartja meg a játékost mindkét irányból.
- A 3D teraszlapok és kőlépcsők zártak, a lépcsők hátulról is ütköznek.
  A 2D felső út és a dupla ugrással elérhető rejtett lapok egyirányúak.
  A hosszabb pályák árkádjai egyszerűbbek a háromszögkeret tartásához.
- A kapitányarénák üstje és hordója 3D modellt kapott a meglévő modellkészletből.
  A csillár, az arénakar és a titkos kar is 3D-ben kész. Tesztelve a 7. pályán.
- Az előmelegítés csak az aktív nézethez tartozó geometriákat másolja. A
  3D-ben rejtett festett ellenfélkártyák rajzparaméterei nem frissülnek.
  Az 5., 10. és 14. pálya 3D előmelegítése 239→170, 255→173 és 236→170
  geometriai példány. A 17 menükép és a 11 járdadomborzat importja együtt
  15,44 MiB-bal kisebb. A járda 512-es segédtextúráját Mobile alatt képen
  is ellenőriztem a 2. és 14. pályán.
- `looks.tscn` újragenerálva (`tools/collect_looks.gd`).
- Godot 4.7.2 alatt zöld a `foes_smoke` mindkét nézetben, a `captains_smoke`
  az 1–2. pályán, a `side_view_smoke` és a célzott `scene_quality_smoke`.
- Helyi Android teszt-APK 0.2.3 (45), arm64, 156,33 MiB, ellenőrzött tesztaláírás
  és 110 előfordított Mobile shaderfájl. A letöltés a chatben van.
- A GitHub kézi `preview_only` futás az eddigi tesztaláírókulcsot használja.

- Decor kit beépítve (ág `muse/decor-3d`): a hat forma (banner, zászló,
  függő tábla, inda, útjelző, tüskék) igazi 3D kellékként áll az út mellett,
  csak 3D nézetben (2-es layer, sima MeshInstance3D, nincs ütközés, script
  vagy fény), egy közös atlaszról a figure shaderrel festve
  (`assets/decor/`, `tools/import_decor.py`). Elhelyezés:
  `scripts/side_world_decor.gd`, saját seedelt rng, hívás a `_weather`, a
  Meadow és a `_tufts` előtt. A pályánkénti keret (ROOM) a jelenet 60000-es
  tesztkorlátjához mért: a töltelék mért módon csak kb. harmadával enged.
  Új teszt: `tests/decor_smoke.gd`, a CI game listájában. A kit két ruhája
  +Z felé nézett (elölről eltűnt volna), az import fordítja meg őket.
  `collect_looks.gd` lefuttatva: a looks.tscn tartalma változatlan (a decor
  a meglévő figure shadert használja), csak unique_id zaj lett volna.
  Workflow-ellenőrzés: a kézi `preview_only` build nem fér hozzá a release
  aláírókulcshoz (külön tesztkulcs; a release csak secretből, nem-PR
  eseményen, $RUNNER_TEMP-ben dolgozik).

## Folyamatban / blokkolt

- Az SM-A576B telepítési próbája és képkockaideje még mérendő.
- A `muse/decor-3d` ág PR és merge nélkül vár Levi/Claude szavára; a valós
  AAB-méretnövekedés a következő builden mérendő (forrásoldal: +294 KB).

## Következő

- Telefonos próba a 2., 5., 7. és 14. pályán. Mérendő a pályakezdés képkockaideje
  és az első lidérc, majd teraszpróba mindkét irányból.

## Kiadás és munkaszabály

- Main és Play-kiinduló verzió 0.2.3 (45), következő Play-kód legalább 46.
  Csomag `com.fultechstudios.antiknight`, tesztcsomag `.preview`.
  Push, merge, CI-build és Play csak Levi szavára. PR #19 érintetlen.
- Godot 4.7.2 Mobile. A CI-n a `SCRIPT ERROR` és `ERROR:` akkor is bukás,
  ha a smoke `OK`-t ír. Új shader után futtasd a `collect_looks.gd` eszközt.
- Mentés `user://reverse_platformer_progress.cfg`, visszafelé kompatibilis.
  Tesztből nézetváltás `Player/CameraPivot.set_view()`. A
  `tools/ground_side_props.py` egyszer lefutott, újra ne futtasd.
- Play-csomag `store/play/`, weboldal `web/`, a `.jks` Levinél van.
  Az irány az issue #9 és a `docs/BOVITESI-TERV.md`.
