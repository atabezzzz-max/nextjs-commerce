# RIFTBORN – Anime-Kampfspiel für Roblox

Story mit Bossen, PvP 1 gegen 1, 8 Kämpfer. Alle Figuren, Maps und Namen sind eigene Erfindungen. Das Spiel braucht keine hochgeladenen Assets, alles entsteht per Code.

## Starten
1. `Riftborn.rbxl` in Roblox Studio öffnen und **Play** drücken (vorher ist die Welt leer).
2. Zum Speichern: veröffentlichen, dann *Game Settings → Security → Enable Studio Access to API Services*.
3. Gamepässe und Produkte im Creator Hub anlegen und die IDs in `ReplicatedStorage/Shared/Config` eintragen.

## Glatte 3D-Modelle
Die Kämpfer werden beim Start als echte Meshes geformt (`shared/Sculpt`). Im veröffentlichten Spiel muss dafür der Besitzer bei Roblox verifiziert sein und unter *Security* **Allow Mesh & Image APIs** einschalten. Ohne das nutzt das Spiel automatisch abgerundete Formen.

## Steuerung
| Aktion | PC | Controller |
|---|---|---|
| Combo | Linksklick (halten) | X |
| Skills | 1, 2, 3 | Y, R1, L1 |
| Ultimate | G | R2 |
| Ausweichen | Q | B |
| Blocken, kurz vor dem Treffer = Parieren | F (halten) | L2 |
| Gegner anvisieren | R | R3 |
| Pose zeigen | B | Steuerkreuz unten |

Auf dem Handy gibt es Knöpfe.

## Kämpfer
| Name | Stil | Ultimate | Freischalten |
|---|---|---|---|
| Kairo | Boxen, Feuer | Solar Extinction | Start |
| Yuna | Katana, Eis | Thousand Winters | Start |
| Volt | Kickboxen, Blitz | Heaven's Voltage | 2.500 Münzen |
| Brom | Grappler, Erde | Worldbreaker | 6.000 Münzen |
| Nyx | Dolche, Schatten | Eclipse Execution | 12.000 Münzen |
| Seren | Speer, Licht | Spear of the First Dawn | 15.000 Münzen oder Pass |
| Raze | Großschwert, Blut | Crimson Guillotine | 18.000 Münzen oder Pass |
| Astra | Gravitation, Kosmos | Supernova Requiem | 22.000 Münzen oder Pass |

## Code
- `shared/Fighters` – Werte, Moves, Bosse, Story · `shared/Anims` – Animationen · `shared/Rig` – Körper, Outfits, Waffen · `shared/Config` – Shop und Balancing
- `server/Combat` – Treffer, Block, Parade · `server/AI` – Gegner, Bosse, Bots · `server/Arenas` – Maps · `server/Main` – Ablauf, Belohnungen, Käufe
- `client/Fx` – Effekte · `client/Cinema` – Kamera, Licht, Zeitlupe · `client/UI` – Menüs · `client/Animator` – spielt Animationen ab

Bauen: `rojo build -o Riftborn.rbxl`
