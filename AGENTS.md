# AGENTS.md — AntiKnight munkaszabályok

Minden munkamenet ezzel indul: AGENTS.md → CODEMAP.md (csak a feladathoz tartozó
szakasz) → HANDOFF.md → utána a konkrét fájlok. Ne olvass végig nagy fájlokat,
ha a CODEMAP célzottan odavisz.

## Projekt
- AntiKnight: eredeti, Nintendo-mentes 3D platform-akció, Android.
- A játékos az antihős; ellenfelei a „jók". Két nézet: side view + third-person.
- Motor: Godot 4.7.2 stable, GDScript, Mobile renderer. Nem Unreal, nem Three.js.
- Irány: issue #9 — Godot generator rebuild (10 biome, 700–1300 m pályák,
  3 nehézségi profil, seedelt generátor, segment streaming).

## Szerepek
- Levi: tulajdonos. Döntés, jóváhagyás, telefonos próba. Push/merge/Play csak a szavára.
- Chucky: koordinátor + tervező (koncepció, mockupok, asset-lista, QA).
- Kód-szál: csak kód (scripts/, tests/, generátor-scene-ek, ASSET_CONTRACT.md).
- Grafika-szál: csak assetek (assets/, art/), .blend + .glb párokban.
  Játék-.tscn-t nem módosít, a beépítés a kód-szál dolga.

## Kemény szabályok
- Nintendo-név, -karakter, -asset, -zene tilos. Minden eredeti.
- A másik szál fájljait ne írd át; hibát a HANDOFF.md-be jegyezz fel.
- Késznek csak ellenőrzött eredményt jelents: CI/teszt/render, nem bemondás.
- Minden munkakör végén frissítsd a HANDOFF.md-t (kész / következő / blokkolt).
  Limit vagy munkamenet-váltás esetén a HANDOFF az átadás alapja.
- Mentésformátum (user://reverse_platformer_progress.cfg) visszafelé kompatibilis maradjon.
- Jelentés magyarul, röviden: Kész / Folyamatban / Hibás-blokkolt / Következő /
  Levi döntése kell.

## Token-optimalizálás (kötelező — TrainPilot/Crusoe bevált rend)
- Induló olvasás csak: ez a fájl + HANDOFF.md + a CODEMAP feladathez tartozó
  szakasza. Cél: az induló olvasás összesen ≤ 10 KB körül maradjon.
- Előbb KERESS, aztán olvass: függvény-/osztálynevet grep/rg kereséssel találj meg,
  és csak a találat körüli szakaszt olvasd el (offset/limit), sosem az egész fájlt.
  200 sornál hosszabb fájlt egészben csak kifejezett okkal nyiss meg.
- Amit ebben a munkamenetben már elolvastál, ne olvasd újra — jegyezd fel a lényeget
  a HANDOFF-ba, és onnan dolgozz.
- Nagy átfogó vizsgálatot (egész repó, sok fájl) alügynök végezzen, aki csak
  ÖSSZEFOGLALÓT ad vissza, nyers fájltartalmat nem.
- Bináris fájlt (.blend, .glb, kép) sosem olvasunk szövegként; metaadatot
  szkripttel összegzett formában kérünk le (pl. glTF node-lista, méret, darabszám).
- A HANDOFF.md maradjon ≤ 3 KB: a lezárt tételek a git-történetbe/docs-archívba
  mennek, nem gyűlnek a fájlban. Új szabály a CODEMAP/AGENTS megfelelő szakaszába
  kerül, nem új dokumentumba.
- Jelentés rövid és tételes; kódot csak a változó szakaszt mutasd, ne az egész fájlt.

## Modellbeosztás
- Koordinátor: Chucky (itt) / Codexben Sol 6.2 (fő chat) — munkát oszt, összegez.
- Kód: Codex Sol 6.2 High (tartalék úton), itt a kód-szál.
- Grafika: Codex Astra 6.3 High (3D is), itt a grafika-szál.
- Claude (ha használatban): Sonnet medium dolgozik, nagy munkát Opus kap delegálva.

## Render-mérce
- A 12 pontos render-lista állapota (mi él / fake / kapcsolható / Mobile-ban nincs): `docs/RENDER-12.md`. A második 12-es lista jelöltjei: `docs/RENDER-JELOLTEK.md`.

## Build és teszt
- Helyi Godot-futtatás nem feltétel; a mérvadó a GitHub CI
  (.github/workflows/android-build.yml): 10 smoke + mind a 2–10. pálya végigjárva,
  debug APK, titkokkal aláírt AAB és APK (Godot 4.7.2).
- Bukott assert mellett is „OK” és exit 0 jöhet: a naplóban az ERROR sor számít.
- Keystore, jelszó soha nem kerülhet a repóba (nyilvános). Titkok, kiadás:
  `store/play/README.md`.
- Új mechanikához smoke-teszt is jár a tests/stage_smoke.gd mintájára.
