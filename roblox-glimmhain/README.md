# 🌟 Glimmhain – Züchten · Mutieren · Klauen

Ein eigenes Roblox-Spiel. Es mischt die drei Spielmechaniken, die auf Roblox gerade am meisten Spieler anziehen und am meisten Geld verdienen. Name, Kreaturen und Systeme sind selbst erfunden und von keinem bestehenden Spiel übernommen.

## 1. Marktanalyse (Stand Dezember 2026)

| Was funktioniert | Beispiele | Was Glimmhain davon übernimmt |
|---|---|---|
| **Sammeln + Klauen von Basen** | Steal An Egg (Rekord: über 14 Mio. Spieler gleichzeitig, Sept. 2026), Steal a Brainrot (13 Mio.) | Andere Spieler können ausgewachsene Glimmlinge klauen und nach Hause tragen. Die eigene Basis lässt sich sperren. |
| **Idle-Wachstum + Shop-Restock + Wetter-Mutationen** | Grow a Garden | Glimmlinge wachsen auch offline weiter. Der Shop füllt sich alle 5 Minuten neu auf. Wetter-Events lösen seltene Mutationen aus. |
| **Gamepässe, zeitlich begrenzte Items, Server-weite Käufe** | Blox Fruits, Adopt Me!, Rivals (laut Schätzungen jeweils 5–15 Mio. $ pro Monat) | 4 Gamepässe und 6 Dev-Products, darunter Käufe, die **alle** Spieler auf dem Server sehen. |

Die gemeinsamen Erfolgsfaktoren der Top-Spiele:
- In 10 Sekunden verständlich
- Zahlen steigen ständig (Idle-Einkommen)
- **Angst, etwas zu verpassen** (Restock-Timer, Wetter-Events)
- **Soziale Spannung** (Klauen)
- Käufe, die andere Spieler sehen

## 2. Spielablauf

1. Jeder Spieler bekommt eine eigene Basis mit 8 Beeten (bis zu 12 mit Gamepass).
2. Am **Glimmling-Shop** in der Mitte kauft man Glimmlinge mit Münzen. Es gibt 12 Arten in 7 Seltenheiten, von der *Funkelmaus* bis zum *Glimmkönig* (GEHEIM).
3. Glimmlinge wachsen heran und bringen danach **Münzen pro Sekunde**.
4. Beim Auswachsen wird eine **Mutation** gewürfelt: Golden x3, Diamant x6. Bei Wetter kommen dazu: Elektro x2,5, Kosmisch x8, Blutmond x12.
5. Alle 10 Minuten startet ein **Wetter-Event**. Dann lohnt es sich, gerade jetzt etwas zu pflanzen.
6. **Klauen:** `F` gedrückt halten bei einem fremden Glimmling. Danach muss man ihn langsamer in die eigene Basis tragen. Berührt einen der Besitzer, ist er erwischt.
7. **Schloss:** Sperrt die eigene Basis 60 Sekunden lang (mit Gamepass 120 Sekunden), danach Abklingzeit.
8. **Rebirth:** Setzt den Fortschritt zurück und gibt dafür dauerhaft +50 % Einkommen.
9. **Globale Bestenliste** in der Lobby (über alle Server), **Tutorial-Hinweise** für neue Spieler, schwebende Glimmlinge.
10. **Tagesbonus** mit Serie, **Offline-Einkommen** (25 %, höchstens 8 Stunden) und automatisches Speichern.

## 2b. Anime-Look & Effekte

- **Anime-Gesichter:** große glänzende Augen mit Lichtpunkten, Wangenröte, schwarze Umrisslinien (Highlight pro Basis)
- **12 Elemente** mit eigenen Körperteilen und Effekten: Funken, Natur (Pilzhut), Licht (Fühler, Glühflügel), Nebel (3 Schwänze, Nebel), Eis (Kristalle, kreisende Splitter), Kosmos (Sternenring), Feuer (Flammenstacheln, echtes Feuer), Aurora (Leuchtgeweih, Regenbogen), Blitz (Hörner, Flügel, knisternde Blitze), Phönix (Flammenflügel), Leere (Schwarzes-Loch-Ring), Göttlich (Krone, Heiligenschein, Lichtsäule)
- **Animationen:** hüpfen, federn, schweben, umschauen; Ohren und Schwänze wackeln, Flügel schlagen, Ringe kreisen
- **Power-Ups:** Legendäre und höhere Glimmlinge springen zufällig mit Doppeldrehung, Funkenexplosion und Schockwelle
- **Mutationen** verändern das Aussehen: Golden (Metallglanz), Diamant (Glas), Elektro (Blitze), Kosmisch (Sternenring), Blutmond (rotes Feuer)
- **Momente:** Lichtsäule beim Kauf, Schockwelle beim Auswachsen, riesiger Anime-Schriftzug bei Mutationen ("GOLDEN!!"), Münzexplosion beim Verkaufen, Kamera-Wackeln bei großen Momenten
- **Glimmling-Galerie** in der Lobby mit allen 12 Arten auf leuchtenden Sockeln
- Code: `src/shared/CreatureBuilder.luau` (Aussehen), `src/client/Effects.client.luau` (Animationen & Effekte)

## 3. Monetarisierung

| Typ | Name | Wirkung | Preisvorschlag |
|---|---|---|---|
| Gamepass | VIP | 2x Münzen, Krone im Namen | 199 R$ |
| Gamepass | +4 Beete | 12 statt 8 Plätze | 149 R$ |
| Gamepass | Glücksbringer | 2x Mutations-Chance | 249 R$ |
| Gamepass | Super-Schloss | Sperre 120 statt 60 Sekunden | 99 R$ |
| Product | **Wetter beschwören** | Event für den **ganzen Server**, mit Namen des Käufers angekündigt | 149 R$ |
| Product | **Server-Restock** | Shop für **alle** sofort auffüllen | 39 R$ |
| Product | Münzbeutel / Münztruhe | 10 bzw. 60 Minuten Einkommen | 25 / 99 R$ |
| Product | Glückstrank | 15 Minuten 3x Glück | 49 R$ |
| Product | Turbo-Dünger | Alles sofort ausgewachsen | 29 R$ |

Die Münz-Pakete wachsen mit dem Einkommen des Spielers mit. So bleiben sie auch für weit fortgeschrittene Spieler interessant.

**Regeln von Roblox beachten:**
- Es gibt **keine** zufälligen Items für Robux, also keine Lootboxen. Der Shop kostet nur Ingame-Münzen, und seine Chancen werden im Spiel angezeigt.
- Sollten später Eier oder Kisten gegen Robux dazukommen, müssen deren Chancen laut Roblox-Richtlinien offen angezeigt werden.

## 4. Installation

**Am schnellsten:** `Glimmhain.rbxl` herunterladen, per Doppelklick in Roblox Studio öffnen, dann mit Schritt 3 weitermachen.

**Für Entwickler (mit Rojo):**

1. [Rojo](https://rojo.space) installieren (z. B. über Aftman oder das VS-Code-Plugin) und dazu das Rojo-Plugin in Roblox Studio.
2. In diesem Ordner `rojo serve` ausführen und in Studio im Rojo-Plugin auf **Connect** klicken.
3. In Studio unter *Game Settings → Security* die Option **Enable Studio Access to API Services** aktivieren. Ohne diese Option wird nichts gespeichert.
4. Auf **Play** drücken. Die komplette Map (Shop, 8 Basen, Beete) wird per Code erzeugt, ein Place-File ist nicht nötig.
5. Veröffentlichen: *File → Publish to Roblox*.
6. Im **Creator Hub** unter *Monetization* die 4 Gamepässe und 6 Developer Products anlegen. Ihre IDs in `src/shared/Config.luau` eintragen (`Config.GamePasses` / `Config.DevProducts`).

## 5. Dateien

```
default.project.json         Rojo-Projekt
src/shared/Config.luau       Balancing, Kreaturen, Mutationen, Preise, IDs
src/server/DataService.luau  Speichern/Laden (DataStore, Wiederholungen, kein Speichern bei Ladefehler)
src/server/Main.server.luau  Map, Basen, Shop, Wachstum, Wetter, Klauen, Schloss, Rebirth, Käufe
src/client/UI.client.luau    HUD, Shop, Robux-Shop, Timer, Benachrichtigungen
```

## 6. Was du noch tun solltest, damit es erfolgreich wird

Der Code ist ein vollständiger, spielbarer Prototyp. Ob er Erfolg hat, entscheiden vor allem diese Punkte:

1. **Eigene 3D-Modelle für die Glimmlinge.** Im Moment sind es einfache Kugelwesen. Die Figuren sind das, was Spieler teilen und sammeln wollen.
2. **Thumbnail und Icon.** Das ist der wichtigste Faktor dafür, wie oft das Spiel angeklickt wird.
3. **Wöchentliche Updates** mit neuen Glimmlingen und Events. Die Top-Spiele aktualisieren fast jede Woche, oft samstags.
4. **TikTok- und YouTube-Shorts** von seltenen Mutationen und erfolgreichen Klau-Aktionen.
5. **Sponsored Ads** auf Roblox, sobald die Spieler länger als 10 Minuten bleiben.
6. Später: **Handel** zwischen Spielern, Bestenlisten über alle Server (OrderedDataStore), eine Gruppe mit Belohnung fürs Beitreten, Session-Locking (z. B. mit ProfileStore).

> Hinweis: Niemand kann garantieren, dass ein Roblox-Spiel profitabel wird. Die Mechaniken sind von den erfolgreichsten Spielen abgeleitet. Den Ausschlag geben am Ende Präsentation, Marketing und regelmäßige Updates.

## Quellen

- [Beebom – Roblox 2026 Replay Stats](https://beebom.com/roblox-2026-replay-stats-revealed/)
- [Statroblox – Top 100 Roblox Games 2026](https://statroblox.com/top-100/2026)
- [Bloxism – Most Played (Dezember 2026)](https://bloxism.com/charts/most-played)
- [RoWatcher – Highest-Earning Roblox Games 2026](https://rowatcher.com/news/the-10-highest-earning-roblox-games-in-2026-and-what-they-mean-for-the-platform)
- [Bloxprices – Live-Charts & Umsatzschätzungen](https://www.bloxprices.com/)
