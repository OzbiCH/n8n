# n8n vom Handy aus starten

Mit dem Workflow **📱 n8n starten** läuft n8n auf einem GitHub-Server. Du bekommst
einen Link, den du im Handy-Browser öffnest. Einen eigenen Computer oder Server
brauchst du dafür nicht, und für öffentliche Repos ist es kostenlos.

## Einmal einrichten (ca. 5 Minuten)

Am einfachsten im Handy-Browser auf github.com. Wenn ein Menü fehlt, wähle im
Browser «Desktop-Website».

1. **Actions einschalten:** Repo öffnen → Tab **Actions** →
   *I understand my workflows, go ahead and enable them*.
2. **Zwei Secrets anlegen:** **Settings** → **Secrets and variables** → **Actions** →
   **New repository secret**
   - `N8N_OWNER_EMAIL`: deine Login-E-Mail für n8n
   - `N8N_OWNER_PASSWORD`: dein Login-Passwort für n8n. Es braucht mindestens
     8 Zeichen mit einer Zahl und einem Grossbuchstaben. Nimm besser 12 oder mehr
     Zeichen und eines, das du sonst nirgends benutzt, denn damit werden auch die
     gespeicherten Daten verschlüsselt.

## Starten

1. GitHub-App → Repo **n8n** → **Actions** → **📱 n8n starten** → **Run workflow**
2. Dauer wählen (1 bis 5½ Stunden) → **Run workflow**
3. Nach 1 bis 2 Minuten den Run öffnen. Oben steht **✅ n8n läuft** mit dem Link.
   Den Link findest du auch im Schritt *n8n starten*.
4. Mit E-Mail und Passwort aus den Secrets einloggen.

## Button auf dem Home-Bildschirm

**Einfach, ohne Token:** Öffne im Handy-Browser
<https://github.com/OzbiCH/n8n/actions/workflows/n8n-handy.yml>, tippe auf
**Teilen** → **Zum Home-Bildschirm** (Android: **⋮** → **Zum Startbildschirm
hinzufügen**). Das Symbol öffnet die Seite mit dem Knopf **Run workflow**.

**Ein Tipp startet n8n sofort:** Dafür braucht der Button einen eigenen Token.

1. Token erstellen: <https://github.com/settings/personal-access-tokens/new>
   - Repository access: **Only select repositories** → `OzbiCH/n8n`
   - Permissions → Repository permissions → **Actions: Read and write**
   - **Generate token** und den Token kopieren. Er gehört nur in den Button,
     nirgendwo sonst hin.
2. Den Button bauen. Er schickt diese Anfrage:
   - Methode **POST** an
     `https://api.github.com/repos/OzbiCH/n8n/actions/workflows/n8n-handy.yml/dispatches`
   - Header `Authorization`: `Bearer DEIN_TOKEN`
   - Header `Accept`: `application/vnd.github+json`
   - Inhalt (JSON): `{"ref": "master", "inputs": {"dauer": "2 Stunden"}}`

   **iPhone (App Kurzbefehle):** **+** → Aktion **Inhalte von URL abrufen** →
   URL von oben, Methode POST, die zwei Header, *Hauptteil anfordern* = JSON mit
   `ref` = `master` und `inputs` (Wörterbuch) mit `dauer` = `2 Stunden`. Danach
   die Aktion **URLs öffnen** mit
   `https://github.com/OzbiCH/n8n/actions/workflows/n8n-handy.yml`, damit du
   gleich den Link siehst. Dann **Teilen** → **Zum Home-Bildschirm**.

   **Android (App «HTTP Shortcuts» aus dem Play Store):** neuer Shortcut →
   Methode POST, URL, die zwei Header, Request Body *Custom Text* mit Typ
   `application/json` und dem JSON von oben. Den Shortcut dann auf den
   Startbildschirm legen.

Nach dem Tippen dauert es 1 bis 2 Minuten, bis der Link im Run steht.

## Beenden

Den Run abbrechen (**Cancel workflow**). Sonst endet er nach der gewählten Dauer
von selbst. In beiden Fällen werden deine Workflows und Zugangsdaten gespeichert
und beim nächsten Start wieder geladen.

## Ergebnisse per E-Mail bekommen

Beim ersten Start legt n8n den Workflow **📧 Ergebnis per E-Mail an mich** von
selbst an. Als Empfänger steht schon deine Login-E-Mail drin.

**Einmal einrichten (Gmail):**

1. App-Passwort erstellen: <https://myaccount.google.com/apppasswords>. Dafür
   muss die Bestätigung in zwei Schritten eingeschaltet sein. Als Name `n8n`
   eingeben und das 16-stellige Passwort kopieren.
2. In n8n den Workflow öffnen → Node **E-Mail an mich senden** → Credential →
   **Create new credential**:
   - User: deine Gmail-Adresse
   - Password: das App-Passwort
   - Host: `smtp.gmail.com`
   - Port: `465`
   - SSL/TLS: an
3. Speichern und **Execute workflow** antippen. Es kommt eine Test-Mail.
4. **Publish** antippen. Ohne das lässt sich der Workflow nicht aufrufen. Nach
   jeder Änderung daran erneut auf Publish tippen.

Andere Anbieter funktionieren genauso. Host und Port findest du in der Hilfe
deines Anbieters unter «SMTP».

**Benutzen:** In deinem Workflow am Ende den Node **Execute Workflow** anhängen
→ Workflow: *From list* → **📧 Ergebnis per E-Mail an mich**. Alles, was dort
ankommt, bekommst du als E-Mail. Ein Feld `betreff` bestimmt den Betreff.

## Kundensuche

Findet Firmen einer Branche in einer Gemeinde oder einem Bezirk, prüft ihre
Websites und schickt dir **nur die passenden Firmen** per E-Mail. Zu jeder
Firma bekommst du:

- eine Note von 1 bis 10 und eine kurze Begründung,
- das passende Angebot und Ideen für weitere Produkte im Gespräch,
- einen fertigen Mail-Entwurf mit einem **Kurz-Check** ihres Auftritts im
  Internet.

Dazu kommt eine CSV-Datei für Excel.

**Einmal einrichten:**

1. **📧 Ergebnis per E-Mail an mich** einrichten und veröffentlichen (siehe
   oben).
2. In **🔎 Kundensuche** den Node **⚙️ Mein Angebot** öffnen und deine zwei
   Marken eintragen:
   - `gastro` gilt für Restaurants, Cafés, Bars und Hotels.
   - `standard` gilt für alle anderen Firmen.

   Je Marke trägst du ein:
   - den Namen,
   - die Unterschrift unter den Entwürfen,
   - die Adresse, von der du schreibst,
   - womit der Knopf den Entwurf öffnet: `mailapp`, `gmail` oder `outlook`,
   - die Farbe der Marke in der Liste,
   - den Ton: `anrede` ist `ihr` (kollegial ans ganze Team) oder `sie`
     (geschäftlich), dazu erste Zeile, Gruss und ein Satz, wie es klingen soll,
   - bei `staerken` was für dich spricht. Die KI nimmt höchstens einen Punkt
     pro Mail.

   Darunter steht in `BRANCHEN` pro Branche der typische Einwand, deine Antwort,
   wie du das Hauptangebot in einfachen Worten erklärst (`pitch`) und deine
   Produkte. Das erste Produkt ist das Hauptangebot. Schreib die Texte so, wie
   du sie am Telefon sagen würdest.
3. Einen Gemini-Schlüssel holen (gratis): https://aistudio.google.com/apikey.
   Im Node **KI-Bewertung (Gemini)** → Credential → *Create new* → Schlüssel
   einfügen.
4. **Publish** antippen.

**Suchen:**

1. Im Run von **📱 n8n starten** den Link **🔎 Kundensuche** antippen. Er steht
   auch im Schritt *n8n starten*: `…trycloudflare.com/form/kundensuche`.
2. Mit E-Mail und Passwort aus den Secrets anmelden.
3. Gemeinde oder Bezirk eingeben (z. B. `Bezirk Baden`, `Wil SG`). Dann eine
   oder mehrere Branchen eingeben (z. B. `Restaurant` oder
   `Restaurant, Garage`) und das Land wählen. Danach **Suchen** antippen.
4. Nach 1 bis 5 Minuten kommt die Liste per E-Mail, nach Marke getrennt.
   **Entwurf öffnen** öffnet die Mail an die Firma. Lies sie, pass sie an und
   schick sie selbst.

**So ist ein Entwurf aufgebaut:**

1. Die erste Zeile der Marke, zum Beispiel «Hallo zusammen» oder «Guten Tag».
2. Eine Beobachtung zu genau dieser Firma, zum Beispiel «Eure Speisekarte ist
   als PDF drauf» oder «Auf der Startseite fehlt eine Online-Terminbuchung»,
   mit etwas, das nur auf ihrer Startseite steht.
3. Genau ein Angebot, als Nutzen für die Firma. Den typischen Einwand der
   Branche nimmt der Text nebenbei auf.
4. Der nächste Schritt, zum Beispiel ein kurzer Besuch oder ein Gespräch.
5. Ein Satz zum Abmelden, dann der Gruss und die Unterschrift der Marke.
6. Ein PS mit bis zu drei weiteren Punkten aus dem Kurz-Check.

Die ganze Mail bleibt in der Anrede der Marke, also nur «ihr» oder nur «Sie».
Sie soll klingen, als hättest du sie selbst geschrieben: kurze Sätze, keine
Werbewörter, keine Emojis, keine Gedankenstriche, keine zwei Mails gleich. In
der Liste siehst du nur den persönlichen Teil und das PS. **Entwurf öffnen**
zeigt die ganze Mail.

**So entsteht die Bewertung:**

- Die Firmen stammen aus OpenStreetMap (gratis, ohne Konto). Fehlt dort die
  E-Mail, sucht das System sie auf der Website, im Impressum und auf der
  Kontaktseite.
- Filialen von Ketten (Migros, Coop, AMAG …) lässt das System weg. Mit
  `KETTEN_WEGLASSEN = false` bewertet es sie mit.
- Firmen ohne E-Mail, Telefon und Website lässt das System weg, weil man sie
  nicht anschreiben kann.
- Geprüft werden bis zu 30 Firmen, die mit E-Mail-Adresse zuerst. Gemessen wird
  nur die Startseite: Handy, HTTPS, Ladezeit, Beschreibung für Google,
  Vorschaubild, Bildbeschreibungen und das Copyright-Jahr. Je nach Branche
  kommen dazu: Speisekarte (als PDF, als Bild oder gar nicht zu finden),
  Online-Bestellung, Online-Terminbuchung und ein Anfrageformular.
- Mit `nur_zusatz: true` prüft der Kurz-Check einer Branche nur diese
  Zusatzpunkte und ob die Seite aufs Handy passt. In der Vorlage gilt das für
  die Gastronomie: Dort geht es um die Speisekarte, nicht um Technik.
- Verlinkte Plattformen wie AutoScout24 oder TheFork erkennt das System. Was
  dort steht, sieht es nicht, und die KI behauptet auch nichts darüber.
- Gemini bewertet je 15 Firmen in einer Anfrage und schreibt die Entwürfe. Eine
  Suche braucht also höchstens 2 Anfragen. Die Punkte im Kurz-Check misst das
  System selbst, nicht die KI.
- Das Gratis-Konto von Google erlaubt nur wenige Anfragen pro Tag und Modell,
  zum Beispiel 20. Für mehr Suchen schaltest du in Google AI Studio die
  Abrechnung ein. `KI_MODELL` im Node **⚙️ Mein Angebot** wählt das Modell.
- Klappt Gemini nicht, bewertet der Kurz-Check allein. Der Entwurf kommt dann
  aus einer Vorlage mit denselben Argumenten und in der Anrede der Marke, und
  die Mail weist darauf hin.

**Branchen:** Viele deutsche Wörter kennt das System (Restaurant, Café,
Coiffeur, Garage, Bäckerei, Zahnarzt, Treuhand …). Unbekannte Wörter sucht es
im Firmennamen. Eigene Wörter ergänzt du im Node **Firmen suchen** in der
Liste `BRANCHEN`.

**Bitte beachten:** Schreib Firmen einzeln und persönlich an. Massenwerbung per
E-Mail ohne Einwilligung ist in der Schweiz verboten (UWG Art. 3 Abs. 1 lit. o).
Nicht jede Firma ist in OpenStreetMap eingetragen, die Liste ist also nie ganz
vollständig.

## Gut zu wissen

- **Neuer Link bei jedem Start.** Webhook- und Formular-URLs ändern sich deshalb
  auch jedes Mal.
- **Workflows laufen nur, solange n8n läuft.** Zeitgesteuerte Workflows laufen also
  nicht über Nacht.
- **Gespeichert wird verschlüsselt** als Artifact `n8n-daten` und 90 Tage
  aufbewahrt. Wenn du 90 Tage lang nicht startest, sind die Daten weg.
- **Passwort-Secret nicht ändern**, sonst lässt sich das alte Backup nicht mehr
  öffnen. Falls es doch passiert: einmal mit *Mit leeren Daten starten* neu
  beginnen.
- **Das Repo ist öffentlich.** Jeder kann die Run-Logs mit dem Link sehen. n8n ist
  aber nur mit deinem Login nutzbar: Das Konto wird angelegt, bevor der Link
  erscheint, und die Secrets werden in den Logs ausgeblendet.
- Gestartet wird das offizielle n8n-Image in der neusten Version, kein Build aus
  dem Code in diesem Repo. Version und Zeitzone (`Europe/Zurich`) stehen oben in
  `.github/workflows/n8n-handy.yml`.
- Falls nach dem Einschalten auch die Original-Workflows von n8n laufen und
  fehlschlagen (z. B. *Docker Nightly Image CI*), kannst du sie abschalten:
  **Actions** → Workflow wählen → **···** → **Disable workflow**.
