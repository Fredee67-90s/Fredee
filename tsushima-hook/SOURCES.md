# The Long Way to Tsushima (hook-first cut) — sources

Every date, number and place on screen, with where it came from. Checked before the
script was written; figures that sources disagree on are flagged.

## The voyage

| On screen | Fact | Source |
|---|---|---|
| `LIBAU, 15 OCT 1904` | The squadrons left Reval (Tallinn) and Libau (Liepāja) on 15–16 October 1904 | [Battle of Tsushima](https://en.wikipedia.org/wiki/Battle_of_Tsushima) |
| `48 ships.` | The force sailing in October 1904 numbered 48 ships and auxiliaries | same |
| `3,812 N. MILES DIRECT` | Great-circle Libau → Port Arthur, computed here: 7,060 km = 3,812 nmi | own calculation (haversine) |
| `SUEZ: SPLIT 3 NOV 1904` | The fleet separated after leaving Tangier on 3 Nov 1904; lighter ships took Suez, the newer battleships the Cape | same |
| `60 GERMAN COLLIERS` / `500,000 TONS OF COAL` | Warships could not legally enter neutral ports; ~500,000 short tons of coal and 30–40 re-coalings were needed to reach French Indochina, supplied by 60 colliers of the Hamburg-Amerika Line | same |
| `ANCHORED, DEC 1904` | The Second Pacific Squadron reached Nosy Be, Madagascar, in late December 1904 | same |
| `PORT ARTHUR FELL, 2 JAN 1905` | Port Arthur had already fallen on 2 January, just after the squadron arrived at Nosy Be; the objective shifted to Vladivostok | same |
| `18,000` `NAUTICAL MILES` / "Seven months" | "had sailed over seven months and 18,000 nautical miles (33,000 km) from the Baltic Sea" | same |

## The Dogger Bank incident

| On screen | Fact | Source |
|---|---|---|
| `DOGGER BANK` / `21 October 1904` | Night of 21/22 October 1904 | [Dogger Bank incident](https://en.wikipedia.org/wiki/Dogger_Bank_incident) |
| `HULL TRAWLERS` | Civilian trawlers from Kingston upon Hull, mistaken for Japanese torpedo boats | same |
| `500 SHELLS` `FIRED, REPORTEDLY` | The battleship *Oryol* "reportedly" fired more than 500 shells without hitting anything — an anecdote, hence the qualifier on screen | same |
| clipping text | Trawler *Crane* sunk, her skipper and boatswain killed; six more fishermen hurt; a Russian sailor and an Orthodox priest killed by friendly fire aboard *Aurora*; ten minutes of firing | same |
| `28 BATTLESHIPS RAISE STEAM` | 28 battleships of the Home Fleet ordered to raise steam | same |
| `RUSSIA PAID £66,000` | Russia voluntarily paid £66,000 compensation after the Hague-based commission of inquiry | same |

## The battle

| On screen | Fact | Source |
|---|---|---|
| `27 May 1905` / `TSUSHIMA STRAIT` | Fought 27–28 May 1905 in the Tsushima Strait | [Battle of Tsushima](https://en.wikipedia.org/wiki/Battle_of_Tsushima) |
| `ADM. TOGO` | Japanese Combined Fleet under Admiral Tōgō Heihachirō. The figure is a generic cartoon officer, not a likeness | same |
| `38 SHIPS AT TSUSHIMA` | The Second and Third Pacific Squadrons numbered 38 at the strait — not the 48 that left the Baltic, which is why the tag says "at Tsushima" | same |
| `THREE.` `OF THIRTY-EIGHT` | "one cruiser and two destroyers reaching Vladivostok" | same |
| `5,045 dead.` | Infobox: 5,045 dead, 803 injured, 6,016 captured (Japanese: 117 dead) | same |

## Corrected in this cut

- **"Six days earlier", not eight.** The first cut said "Eight days out". The squadrons left
  Reval and Libau on 15-16 October 1904 and the Dogger Bank incident was the night of 21/22
  October: that is six days, seven at the outside. The hook-first cut says six.
- **`4,807 NAUTICAL MILES`** — great-circle Dogger Bank to the Tsushima Strait, computed here
  (8,902 km). This is what the voiceover's "nearly five thousand nautical miles" refers to:
  how far away Japan was on the night the fleet opened fire on British fishing boats.

## Disputed or approximated

- **18,000 nautical miles.** The article's lead says 18,000 nmi (33,000 km); later it says
  "29,000 km (18,000 mi)" — the two are inconsistent in units. A great-circle sum of the Cape
  route computed here gives 14,956 nmi / 27,699 km, and real steaming distance always exceeds
  great-circle, so 18,000 nmi is credible and is the figure usually cited. Used as the
  commonly cited figure.
- **Russian casualties.** The infobox gives 5,045 dead; the body text says "more than 5,000";
  other summaries give 4,380. The infobox figure is used.
- **The Russian Empire outline.** Natural Earth ships only modern borders, so the cross-hatched
  empire is approximated from modern polygons (Russia, Finland, the Baltic states, Belarus,
  Ukraine, Moldova, the Caucasus, Central Asia and Poland). It is an approximation of the 1904
  extent, not a surveyed border, and no national boundary lines are drawn anywhere on the map.
- **Coastlines** are Natural Earth 1:50m, public domain, simplified at this scale.

## Assets

- Fonts: Libre Caslon Text, Permanent Marker, Special Elite, Anton (Google Fonts, OFL/Apache).
- Map data: [Natural Earth](https://www.naturalearthdata.com/) 1:50m, public domain.
- Sound effects: synthesized in `render.py` (paper slap, marker, typewriter, scribble, slide).
  No third-party audio is used — see the note in the delivery message.
- Voiceover: ElevenLabs, voice "Daniel", generated beat by beat with word-level timestamps.
