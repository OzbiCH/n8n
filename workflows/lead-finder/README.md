# Lead-Finder (kostenlos)

Ein n8n-Workflow, der lokale Firmen **ohne oder mit veralteter Website** findet und nach Bedarf sortiert. Gedacht als kostenlose Alternative zu bezahlten Lead-Tools für Webdesign.

## Was er macht

1. Sucht alle Firmen einer Branche in einer Stadt in **OpenStreetMap** (Overpass-API).
2. Lädt jede Website und prüft: HTTPS, Handy-Tauglichkeit (Viewport), alte Technik (Frames, Flash, Font-Tags), Copyright-Jahr, altes WordPress/Joomla, Baukasten-Seiten, Seitentitel und Meta-Beschreibung.
3. Gibt jeder Firma einen Score von 0 bis 100 und liefert eine **Excel-Datei**, die besten Leads zuoberst.

## Kosten

**0 €.** OpenStreetMap braucht keinen API-Key und keine Kreditkarte. n8n selbst gehostet ist gratis (nur n8n Cloud kostet).

## Einrichten

1. n8n starten, z. B. mit Docker (Anleitung: https://docs.n8n.io/hosting/):
   ```bash
   docker run -it --rm --name n8n -p 5678:5678 -v n8n_data:/home/node/.n8n docker.n8n.io/n8nio/n8n
   ```
   Danach http://localhost:5678 öffnen.
2. Neuen Workflow anlegen, im Menü oben rechts **Import from File** wählen und `lead-finder.json` importieren.
3. Fertig, es sind keine Zugangsdaten nötig.

## Benutzen

**Per Formular (für das ganze Team):** Workflow veröffentlichen (Publish/Activate). Dann im Node „Formular: Suche starten“ die Production-URL öffnen (endet auf `/form/lead-finder`). Branche und Stadt wählen, nach 1 bis 5 Minuten kommt die Excel-Datei.

**Im Editor:** Werte im Node „Einstellungen“ ändern und auf **Execute workflow** klicken. Die Datei liegt danach im Node „Als Excel-Datei“ zum Herunterladen.

## Spalten in der Excel-Datei

Score, Priorität (Hoch/Mittel/Niedrig), Firma, Branche, Adresse, Telefon, Website, Status, Gründe, Öffnungszeiten, Google-Suche (Link), OSM-Eintrag (Link).

Die Spalte **Gründe** ist gleich das Verkaufsargument, z. B. „Kein HTTPS; nicht fürs Handy optimiert; Copyright 2014“.

## Bewertung

| Befund | Punkte |
|---|---|
| Keine Website / nur Social-Media-Profil | 60 |
| Website nicht erreichbar oder Fehlerseite | 45 |
| Kein HTTPS oder ungültiges Zertifikat | 25 |
| Nicht fürs Handy optimiert | 25 |
| Frames, Flash, Font-Tags | 15 |
| Copyright 4+ Jahre alt (2–3 Jahre: 8) | 15 |
| WordPress < 6 / altes Joomla | 10 |
| Baukasten, kein Titel, keine Meta-Beschreibung | je 5 |

Priorität **Hoch** ab 50 Punkten, **Mittel** ab 25. Die Punkte stehen im Node „Lead-Score berechnen“ und lassen sich dort ändern.

## Anpassen

- **Neue Branche:** im Node „Overpass-Abfrage bauen“ eine Zeile in `BRANCHEN` ergänzen (OSM-Tag nachschlagen im [OSM-Wiki](https://wiki.openstreetmap.org/wiki/DE:Map_Features)) und im Formular dieselbe Option hinzufügen. Alternativ im Formular „Andere“ wählen und den Tag direkt eingeben, z. B. `shop=bicycle`.
- **Andere Ausgabe:** statt Excel z. B. einen Google-Sheets-Node anhängen.

## Grenzen

- OpenStreetMap ist nicht vollständig. Nicht jede Firma und nicht jede Website ist eingetragen. Bei „Keine Website“ vor dem Kontakt kurz googeln (Link steht in der Tabelle).
- Den Stadtnamen so schreiben wie in OSM, z. B. „Frankfurt am Main“. Bei gleichnamigen Gebieten werden nur Adressen mit passendem Ort (oder ohne Ortsangabe) übernommen.
- Filialen von Ketten (in OSM mit Marken-ID) werden ausgelassen.
- Höchstens 300 Firmen pro Suche. Die Overpass-API ist kostenlos und wird geteilt: ein paar Suchen am Tag sind ok, keine Dauerschleifen.
- Seiten mit Bot-Schutz erscheinen als „Nicht prüfbar“. Die Ladezeit wird nicht gemessen.

## Kontakt und Recht

Werbe-Mails ohne vorherige Einwilligung sind in Deutschland und der Schweiz unzulässig, auch an Firmen. Darum sammelt der Workflow **keine E-Mail-Adressen**. Sicherer sind ein Brief mit einem kurzen Website-Check oder ein persönlicher Besuch. (Kein Rechtsrat.)

## Getestet

Mit n8n 2.50 (selbst gehostet) und Testdaten: nachgebaute OSM-Antwort und Test-Websites für die Fälle moderne Seite, alte Seite ohne HTTPS, offline, Fehlerseite, Bot-Schutz, Baukasten und nur Instagram. Getestet wurden der Start im Editor und der Formular-Weg mit Excel-Download. Eine echte Abfrage bei der öffentlichen Overpass-API war in der Testumgebung nicht möglich.
