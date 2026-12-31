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

## Beenden

Den Run abbrechen (**Cancel workflow**). Sonst endet er nach der gewählten Dauer
von selbst. In beiden Fällen werden deine Workflows und Zugangsdaten gespeichert
und beim nächsten Start wieder geladen.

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
