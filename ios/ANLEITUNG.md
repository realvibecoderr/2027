# Masterplan 2027 – so kommt die App auf dein iPhone

Du brauchst einen Mac mit **Xcode** (gratis im Mac App Store, Version 15 oder neuer), ein iPhone mit **iOS 17 oder neuer**, ein USB-Kabel und deine Apple-ID. Ein kostenpflichtiger Entwickler-Account ist nicht nötig.

## 1. Projekt öffnen
1. ZIP entpacken.
2. Doppelklick auf **Masterplan.xcodeproj**. Xcode öffnet das Projekt.

## 2. Mit deiner Apple-ID signieren
1. In Xcode oben im Menü: **Xcode → Settings → Accounts**, auf **+** tippen und deine Apple-ID anmelden.
2. Links im Projektnavigator ganz oben auf **Masterplan** (blaues Symbol) klicken.
3. Unter **Targets** „Masterplan“ wählen, dann den Reiter **Signing & Capabilities** öffnen.
4. Bei **Team** deinen Namen wählen („Personal Team“).
5. Falls Xcode meckert, der Bundle Identifier sei vergeben: hinten etwas anhängen, z. B. `com.realvibecoderr.masterplan2027.app`.

## 3. iPhone vorbereiten
1. iPhone per Kabel an den Mac, entsperren, „Diesem Computer vertrauen“ bestätigen.
2. Auf dem iPhone den Entwicklermodus einschalten: **Einstellungen → Datenschutz & Sicherheit → Entwicklermodus → an**. Das iPhone startet neu, danach bestätigen.

## 4. App installieren
1. In Xcode oben in der Leiste dein iPhone als Ziel auswählen (statt eines Simulators).
2. Auf **▶︎** klicken (oder ⌘ + R). Xcode baut die App und installiert sie.
3. Beim allerersten Mal blockiert das iPhone die App. Dann: **Einstellungen → Allgemein → VPN & Geräteverwaltung →** deine Apple-ID **→ Vertrauen**. Danach die App öffnen.

## Gut zu wissen
- **7 Tage:** Mit einer kostenlosen Apple-ID läuft die App 7 Tage. Danach das iPhone wieder anschließen und in Xcode erneut auf **▶︎** klicken. Deine Daten bleiben dabei erhalten. Mit dem Apple Developer Program (99 € pro Jahr) hält eine Installation ein Jahr.
- **Deine Daten** (Gewohnheiten, Ziele, Journal, Vision-Bilder) liegen nur auf deinem iPhone. Wenn du die App löschst, sind sie weg.
- **Mitteilungen:** Beim ersten Start des Fokus-Timers fragt die App, ob sie dich benachrichtigen darf, wenn der Block vorbei ist.
- **Wallpaper:** Im Tab „Vision“ auf „Als Wallpaper“ tippen, dann „Teilen → Bild sichern“. In den iPhone-Einstellungen unter „Hintergrundbild“ als Sperrbildschirm wählen.
- **Fehler beim Bauen?** Kopier die rote Fehlermeldung aus Xcode und schick sie Claude, dann wird sie behoben.

## Was in der App steckt
- **Heute:** Level und XP, dein tägliches Versprechen (Knopf gedrückt halten), „Nie zweimal hintereinander“-Warnung, Frosch und Top 3, Gewohnheiten mit Serien und 2-Minuten-Versionen, Wasser, Energie-Check-in, Morgen- und Abendroutine, Abendreflexion.
- **Vision:** sechs Vision Boards (Cover, Körper, Social, Modeln, Geld, Mindset) mit deinen Fotos, Identitätssatz, Vision-Modus im Vollbild und Sperrbildschirm-Wallpaper.
- **Ziele:** Lebensrad, Ziele mit Meilensteinen pro Quartal, Zahlen (Follower, Einnahmen, Bewerbungen), Brief von deinem Zukunfts-Ich, Monats-Check-in und Jahresritual als fertige Nachricht für Claude.
- **Fokus:** Fokus-Timer (25, 50 oder 5 Minuten) mit Mitteilung, 2-Minuten-Visualisierung mit Stimme, Wenn-dann-Pläne.
- **Woche:** Momentum, Tages-Diagramm, Lebensbereiche, „2027 in Wochen“, Serien, Wochenplan, Sonntags-Reset, Wochenreview.
