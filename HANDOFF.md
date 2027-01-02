# HANDOFF — AntiKnight

## Kész

- A lidérc 3D tűzeffektje az 5., 10. és 14. pályán előmelegítve fut.
  Egy példány 576 háromszög és 3 rajzhívás. Oldalnézetben festett kártya látszik.
- A 3D ugróblokkok, teraszlapok és kőlépcsők zártak, hátulról is ütköznek.
  A 2D felső út és a dupla ugrással elérhető rejtett lapok egyirányúak.
  A hosszabb pályák árkádjai egyszerűbbek a háromszögkeret tartásához.
- Az arénák üstje, hordója, csillárja és karja, valamint a titkos kar
  térbeli modellt kapott a 3D nézetben. A harc és a kapcsolások tesztelve.
- Az előmelegítés csak az aktív nézet geometriáit másolja. Az 5., 10. és 14.
  pálya 3D előmelegítése 239→170, 255→173 és 236→170 geometriai példány.
  A 17 menükép és a 11 járdadomborzat importja együtt 15,44 MiB-bal kisebb.
- A hat 3D díszletforma közös atlaszt használ (`assets/decor/`, import
  `tools/import_decor.py`). A pályák meglévő festett kellékei mellett állnak,
  csak a 3D nézetben, 70 méteres láthatósági távolsággal. Az új földi
  kellékek helyet hagynak a meglévő előtéri díszletnek. Az 1. pálya
  zászlótakarását a 77-es maghoz tartozó teszt ellenőrzi.
- A decor tesztbuild minden GitHub-teszten átment és a korábbi előnézeti
  kulccsal készült. APK 156,53 MiB, a letöltés a chatben van. A beolvasztás
  előtti zászlójavítással a `decor_smoke` és a `world_art_smoke` újrafutott.
- A pályaváltás megszakításkor kiüríti az előbetöltési kérelmeket és a
  megtartott erőforrásokat. A `stage_door_smoke` valós időben vár az
  előbetöltésre, majd ellenőrzi a megszakított kérelmek felszabadítását.

## Következő

- Telefonos próba az SM-A576B-n a 2., 5., 7. és 14. pályán. Mérendő a
  pályakezdés képkockaideje és az első lidérc, majd teraszpróba mindkét
  irányból. Az AAB méretét a következő kiadásnál kell mérni.

## Kiadás és munkaszabály

- Verzió 0.2.3 (45), következő Play-kód legalább 46. Csomag
  `com.fultechstudios.antiknight`, tesztcsomag `.preview`. A Play preset
  támogatja az x86_64-et a Play Games PC-hez.
- Kézi GitHub `preview_only` futás az eddigi tesztaláírókulccsal. Push,
  merge, CI-build és Play csak Levi szavára.
- Godot 4.7.2 Mobile. A CI-n a `SCRIPT ERROR` és `ERROR:` akkor is bukás,
  ha a smoke `OK`-t ír. Új shader után futtasd a `tools/collect_looks.gd` eszközt.
- Mentés `user://reverse_platformer_progress.cfg`, visszafelé kompatibilis.
  Tesztből nézetváltás `Player/CameraPivot.set_view()`. A
  `tools/ground_side_props.py` egyszer lefutott, újra ne futtasd.
- Play-csomag `store/play/`, weboldal `web/`, a `.jks` Levinél van.
  Az irány az issue #9 és a `docs/BOVITESI-TERV.md`.
