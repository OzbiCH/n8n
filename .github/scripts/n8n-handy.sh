#!/usr/bin/env bash
#
# Startet n8n auf einem GitHub-Actions-Runner und macht es über einen
# Cloudflare-Tunnel per HTTPS erreichbar, damit es sich vom Handy aus
# starten und benutzen lässt. Aufgerufen von .github/workflows/n8n-handy.yml.
#
# Befehle (in dieser Reihenfolge):
#   check      prüft die Secrets N8N_OWNER_EMAIL und N8N_OWNER_PASSWORD
#   restore    lädt das letzte verschlüsselte Backup und entpackt es
#   start      startet Tunnel und n8n, legt beim ersten Start das Konto an
#   keepalive  hält n8n für MINUTES Minuten am Laufen
#   save       stoppt n8n und verschlüsselt die Daten für das nächste Mal
#
# Das Konto wird angelegt, bevor die Adresse irgendwo ausgegeben wird: Die
# Logs eines öffentlichen Repos kann jeder lesen, die Einrichtungsseite von
# n8n darf also nie offen im Netz stehen.

set -euo pipefail

DATA_DIR="${DATA_DIR:-$PWD/n8n-daten}"
WORK_DIR="${WORK_DIR:-$PWD/.n8n-handy}"
N8N_IMAGE="${N8N_IMAGE:-docker.n8n.io/n8nio/n8n:latest}"
ARTIFACT_NAME="${ARTIFACT_NAME:-n8n-daten}"
ZEITZONE="${ZEITZONE:-Europe/Zurich}"
MINUTES="${MINUTES:-120}"
CONTAINER=n8n-handy
PORT=5678
LOCAL_URL="http://127.0.0.1:$PORT"
BACKUP_FILE="$WORK_DIR/$ARTIFACT_NAME.tar.gz.enc"
# Zum Ver- und Entschlüsseln des Backups wird das Passwort-Secret benutzt.
CRYPT_OPTS=(-aes-256-cbc -pbkdf2 -iter 600000 -md sha256 -pass env:N8N_OWNER_PASSWORD)

SUDO=""
if [ "$(id -u)" -ne 0 ]; then SUDO="sudo"; fi

fail() {
	echo "::error title=n8n::$1"
	exit 1
}

output() {
	if [ -n "${GITHUB_OUTPUT:-}" ]; then echo "$1=$2" >>"$GITHUB_OUTPUT"; fi
}

summary() {
	if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then cat >>"$GITHUB_STEP_SUMMARY"; else cat; fi
}

cmd_check() {
	local link="https://github.com/${GITHUB_REPOSITORY:-OzbiCH/n8n}/settings/secrets/actions/new"
	local hint="Lege es hier an (Tab «Secrets», nicht «Variables»): $link"
	local missing=()
	[ -n "${N8N_OWNER_EMAIL:-}" ] || missing+=(N8N_OWNER_EMAIL)
	[ -n "${N8N_OWNER_PASSWORD:-}" ] || missing+=(N8N_OWNER_PASSWORD)

	if [ "${PASSWORD_AS_VARIABLE:-false}" = "true" ]; then
		fail "N8N_OWNER_PASSWORD ist als Variable angelegt, Variablen sind aber nicht geheim. Lösche die Variable im Tab «Variables» und lege das Passwort als Secret an: $link"
	fi
	if [ "${#missing[@]}" -gt 0 ]; then
		fail "GitHub findet ${missing[*]} nicht. Prüfe, ob der Name genau so geschrieben ist (Grossbuchstaben, mit Unterstrichen, ohne Leerzeichen) und unter «Repository secrets» steht. $hint"
	fi

	local pw="$N8N_OWNER_PASSWORD"
	if [ "${#pw}" -lt 8 ] || [ "${#pw}" -gt 64 ] || ! [[ $pw =~ [0-9] ]] || ! [[ $pw =~ [A-Z] ]]; then
		fail "N8N_OWNER_PASSWORD muss 8 bis 64 Zeichen lang sein und mindestens eine Zahl und einen Grossbuchstaben enthalten."
	fi
	echo "Secrets sind gesetzt."
}

decrypt_backup() {
	local file="$1"
	if ! openssl enc -d "${CRYPT_OPTS[@]}" -in "$file" -out "$WORK_DIR/backup.tar.gz" 2>/dev/null ||
		! tar -xzf "$WORK_DIR/backup.tar.gz" -C "$DATA_DIR"; then
		fail "Das gespeicherte Backup lässt sich mit dem aktuellen N8N_OWNER_PASSWORD nicht entschlüsseln. Setze das Secret auf das alte Passwort zurück, oder starte einmal mit «Mit leeren Daten starten» (die alten Daten sind dann nicht mehr erreichbar)."
	fi
	rm -f "$WORK_DIR/backup.tar.gz"
}

cmd_restore() {
	mkdir -p "$DATA_DIR" "$WORK_DIR"
	if [ "${RESET:-false}" = "true" ]; then
		echo "«Mit leeren Daten starten» ist an: n8n startet ohne die alten Daten."
		return
	fi

	local api="${GITHUB_API_URL:-https://api.github.com}/repos/$GITHUB_REPOSITORY/actions/artifacts"
	local auth=(-H "Authorization: Bearer $GH_TOKEN" -H "Accept: application/vnd.github+json")
	local id
	id=$(curl -fsSL "${auth[@]}" "$api?name=$ARTIFACT_NAME&per_page=100" |
		jq -r '[.artifacts[] | select(.expired | not)] | sort_by(.created_at) | last | .id // empty')
	if [ -z "$id" ]; then
		echo "Kein gespeichertes Backup gefunden: n8n startet zum ersten Mal."
		return
	fi

	echo "Lade Backup (Artifact $id) …"
	curl -fsSL "${auth[@]}" -o "$WORK_DIR/backup.zip" "$api/$id/zip"
	unzip -o -q "$WORK_DIR/backup.zip" -d "$WORK_DIR"
	rm -f "$WORK_DIR/backup.zip"
	decrypt_backup "$BACKUP_FILE"
	rm -f "$BACKUP_FILE"
	echo "Backup wiederhergestellt."
}

start_tunnel() {
	command -v cloudflared >/dev/null || fail "cloudflared ist nicht installiert."
	nohup cloudflared tunnel --no-autoupdate --url "$LOCAL_URL" >"$WORK_DIR/cloudflared.log" 2>&1 &
	echo $! >"$WORK_DIR/cloudflared.pid"

	local url=""
	for _ in $(seq 1 60); do
		url=$(grep -oE 'https://[a-z0-9]+(-[a-z0-9]+)+\.trycloudflare\.com' "$WORK_DIR/cloudflared.log" | head -n1 || true)
		[ -n "$url" ] && break
		sleep 2
	done
	if [ -z "$url" ]; then
		cat "$WORK_DIR/cloudflared.log"
		fail "Der Cloudflare-Tunnel liess sich nicht öffnen. Starte den Workflow einfach noch einmal."
	fi
	# Noch nicht ausgeben: Erst muss das Konto stehen.
	echo "$url" >"$WORK_DIR/url"
}

# Gibt true (Konto fehlt noch), false (Konto existiert) oder unknown aus.
setup_state() {
	local state
	state=$(curl -fsS "$LOCAL_URL/rest/settings" 2>/dev/null |
		jq -r '.data.userManagement.showSetupOnFirstLoad' 2>/dev/null || true)
	case "$state" in
	true | false) echo "$state" ;;
	*) echo unknown ;;
	esac
}

setup_owner() {
	case "$(setup_state)" in
	false)
		echo "Konto existiert schon (aus dem Backup)."
		return
		;;
	true) ;;
	*)
		docker stop "$CONTAINER" >/dev/null 2>&1 || true
		fail "n8n meldet nicht, ob schon ein Konto existiert. Aus Sicherheitsgründen wird es nicht freigegeben."
		;;
	esac

	echo "Erster Start: lege dein Konto an …"
	local body response code
	body=$(jq -n --arg email "$N8N_OWNER_EMAIL" --arg password "$N8N_OWNER_PASSWORD" \
		--arg name "${GITHUB_ACTOR:-Owner}" \
		'{email: $email, password: $password, firstName: $name, lastName: "n8n"}')
	response=$(curl -sS -w '\n%{http_code}' -X POST -H 'Content-Type: application/json' \
		--data-binary @- "$LOCAL_URL/rest/owner/setup" <<<"$body")
	code="${response##*$'\n'}"
	if [ "$code" != "200" ] || [ "$(setup_state)" != "false" ]; then
		docker stop "$CONTAINER" >/dev/null 2>&1 || true
		# Nur die Fehlermeldung ausgeben, die Antwort enthält sonst die E-Mail.
		fail "n8n hat das Konto nicht angelegt (HTTP $code): $(jq -r '.message // empty' <<<"${response%$'\n'*}" 2>/dev/null)"
	fi
	echo "Konto angelegt."
}

# Kopiert eine Datei in den Container und führt dort einen n8n-Befehl damit aus.
n8n_with_file() {
	local file="$1"
	shift
	chmod 644 "$file"
	docker cp "$file" "$CONTAINER:/tmp/vorlage.json" >/dev/null
	local status=0
	docker exec "$CONTAINER" n8n "$@" --input=/tmp/vorlage.json >/dev/null 2>&1 || status=$?
	docker exec -u root "$CONTAINER" rm -f /tmp/vorlage.json
	return "$status"
}

# Spielt die Vorlagen aus TEMPLATE_DIR einmal in n8n ein. Jede Vorlage braucht
# eine feste id. Was schon einmal eingespielt wurde, steht in einer Datei im
# Datenordner, damit eine gelöschte Vorlage nicht wieder auftaucht.
import_templates() {
	local dir="${TEMPLATE_DIR:-}" marker=/home/node/.n8n/vorlagen-importiert
	[ -d "$dir" ] || return 0

	local done_ids existing file id tmp
	done_ids=$(docker exec "$CONTAINER" sh -c "cat $marker 2>/dev/null || true")

	# Login für die Formulare (z. B. Kundensuche): dieselben Daten wie für n8n.
	if ! grep -qxF "login:FormularLogin001" <<<"$done_ids"; then
		tmp=$(mktemp)
		jq -n --arg user "$N8N_OWNER_EMAIL" --arg password "$N8N_OWNER_PASSWORD" \
			'[{id: "FormularLogin001", name: "Formular-Login (wie n8n-Login)", type: "httpBasicAuth",
			   data: {user: $user, password: $password}}]' >"$tmp"
		if n8n_with_file "$tmp" import:credentials; then
			docker exec "$CONTAINER" sh -c "echo 'login:FormularLogin001' >> $marker"
		else
			echo "::warning title=n8n::Der Login für die Formulare liess sich nicht anlegen."
		fi
		rm -f "$tmp"
	fi

	existing=$(docker exec "$CONTAINER" n8n list:workflow 2>/dev/null | cut -d'|' -f1 || true)
	for file in "$dir"/*.json; do
		[ -f "$file" ] || continue
		id=$(jq -r '.id // empty' "$file")
		[ -n "$id" ] || continue
		if grep -qxF "$id" <<<"$done_ids"; then continue; fi

		if ! grep -qxF "$id" <<<"$existing"; then
			echo "Spiele Vorlage ein: $(jq -r .name "$file")"
			tmp=$(mktemp)
			# Die Platzhalter-Adresse wird durch deine Login-E-Mail ersetzt.
			jq --arg email "$N8N_OWNER_EMAIL" '(.. | strings) |= gsub("deine\\.adresse@gmail\\.com"; $email)' \
				"$file" >"$tmp"
			if ! n8n_with_file "$tmp" import:workflow; then
				rm -f "$tmp"
				echo "::warning title=n8n::Die Vorlage $(basename "$file") liess sich nicht einspielen."
				continue
			fi
			rm -f "$tmp"
		fi
		docker exec "$CONTAINER" sh -c "echo '$id' >> $marker"
	done
	publish_templates "$dir" "$marker"
}

# Veröffentlicht Vorlagen mit «automatischVeroeffentlichen», einmal pro Vorlage.
# n8n verlangt, dass aufgerufene Workflows (die E-Mail-Vorlage) schon
# veröffentlicht sind; bis dahin wird es bei jedem Start erneut versucht.
publish_templates() {
	local dir="$1" marker="$2" done_ids active file id name
	done_ids=$(docker exec "$CONTAINER" sh -c "cat $marker 2>/dev/null || true")
	active=$(docker exec "$CONTAINER" n8n list:workflow --active=true --onlyId 2>/dev/null || true)
	for file in "$dir"/*.json; do
		[ "$(jq -r '.meta.automatischVeroeffentlichen // false' "$file")" = "true" ] || continue
		id=$(jq -r '.id' "$file")
		name=$(jq -r '.name' "$file")
		if grep -qxF "veroeffentlicht:$id" <<<"$done_ids"; then continue; fi
		if grep -qxF "$id" <<<"$active" || docker exec "$CONTAINER" n8n publish:workflow --id="$id" >/dev/null 2>&1; then
			echo "$name ist veröffentlicht."
			docker exec "$CONTAINER" sh -c "echo 'veroeffentlicht:$id' >> $marker"
		else
			echo "::notice title=n8n::$name ist noch nicht veröffentlicht: Richte zuerst «📧 Ergebnis per E-Mail an mich» ein und tippe dort auf «Publish», danach in «$name» auch."
		fi
	done
}

cmd_start() {
	mkdir -p "$DATA_DIR" "$WORK_DIR"
	start_tunnel
	local url
	url=$(cat "$WORK_DIR/url")

	echo "Starte n8n ($N8N_IMAGE) …"
	# Im Container läuft n8n als Benutzer node (UID 1000).
	$SUDO chown -R 1000:1000 "$DATA_DIR"
	docker pull -q "$N8N_IMAGE" >/dev/null
	docker run -d --name "$CONTAINER" --restart unless-stopped \
		-p "127.0.0.1:$PORT:5678" \
		-v "$DATA_DIR:/home/node/.n8n" \
		-e N8N_LISTEN_ADDRESS=0.0.0.0 \
		-e N8N_EDITOR_BASE_URL="$url" \
		-e WEBHOOK_URL="$url/" \
		-e N8N_WEBHOOK_URL="$url/" \
		-e N8N_PROXY_HOPS=1 \
		-e GENERIC_TIMEZONE="$ZEITZONE" \
		-e TZ="$ZEITZONE" \
		-e N8N_RUNNERS_TASK_TIMEOUT=1800 \
		"$N8N_IMAGE" >/dev/null

	local ready=false
	for _ in $(seq 1 120); do
		if curl -fsS "$LOCAL_URL/healthz/readiness" >/dev/null 2>&1; then
			ready=true
			break
		fi
		sleep 2
	done
	if [ "$ready" != "true" ]; then
		docker logs --tail 80 "$CONTAINER" || true
		fail "n8n ist nicht hochgefahren."
	fi
	setup_owner
	# Ab hier gibt es Daten, die gespeichert werden sollen.
	touch "$WORK_DIR/ready"
	import_templates

	# Bis der neue Tunnel-Name überall bekannt ist, kann es einen Moment dauern.
	local reachable=false
	for _ in $(seq 1 45); do
		if curl -fsS --max-time 10 "$url/healthz" >/dev/null 2>&1; then
			reachable=true
			break
		fi
		sleep 2
	done
	if [ "$reachable" != "true" ]; then
		echo "::warning title=n8n::Der Link antwortet noch nicht. Warte eine Minute und lade die Seite dann neu."
	fi

	local until_time
	until_time=$(TZ="$ZEITZONE" date -d "+$MINUTES minutes" '+%H:%M')
	output url "$url"
	echo "::notice title=n8n läuft bis ca. $until_time Uhr::$url"
	echo
	echo "    n8n läuft:     $url"
	echo "    Kundensuche:   $url/form/kundensuche"
	echo
	summary <<EOF
## ✅ n8n läuft

### 👉 [$url]($url)

Melde dich mit der E-Mail und dem Passwort aus deinen Secrets an
(\`N8N_OWNER_EMAIL\` / \`N8N_OWNER_PASSWORD\`).

### 🔎 Kundensuche: [$url/form/kundensuche]($url/form/kundensuche)

Login wie bei n8n. Die Liste kommt per E-Mail, sobald der Workflow
«📧 Ergebnis per E-Mail an mich» eingerichtet und veröffentlicht ist.

Läuft bis ca. **$until_time Uhr**. Vorher beenden: diesen Run abbrechen (*Cancel workflow*).
Deine Workflows werden auch dann gespeichert.

Der Link gilt nur für diesen Start; beim nächsten Start gibt es einen neuen.
EOF
}

cmd_keepalive() {
	local url pid end now last_note=0
	url=$(cat "$WORK_DIR/url")
	pid=$(cat "$WORK_DIR/cloudflared.pid")
	end=$(($(date +%s) + MINUTES * 60))

	while :; do
		now=$(date +%s)
		[ "$now" -lt "$end" ] || break
		case "$(docker inspect -f '{{.State.Status}}' "$CONTAINER" 2>/dev/null || true)" in
		running | restarting) ;;
		*)
			docker logs --tail 80 "$CONTAINER" || true
			fail "n8n läuft nicht mehr."
			;;
		esac
		if ! kill -0 "$pid" 2>/dev/null; then
			tail -n 40 "$WORK_DIR/cloudflared.log" || true
			fail "Der Tunnel wurde beendet. Starte den Workflow neu, um einen neuen Link zu bekommen."
		fi
		if [ $((now - last_note)) -ge 900 ]; then
			echo "n8n läuft noch ca. $(((end - now) / 60)) Minuten: $url"
			last_note=$now
		fi
		sleep 20
	done
	echo "Zeit ist um, n8n wird beendet und gespeichert."
}

cmd_save() {
	mkdir -p "$WORK_DIR"
	if [ ! -f "$WORK_DIR/ready" ]; then
		echo "n8n wurde nicht gestartet, es gibt nichts zu speichern."
		output saved false
		return
	fi

	# Sauber herunterfahren, damit die SQLite-Datenbank vollständig geschrieben ist.
	docker update --restart=no "$CONTAINER" >/dev/null 2>&1 || true
	docker stop -t 60 "$CONTAINER" >/dev/null 2>&1 || true
	pkill -F "$WORK_DIR/cloudflared.pid" 2>/dev/null || true

	# Die Event-Logs werden nicht gebraucht und machen das Backup nur grösser.
	$SUDO tar -C "$DATA_DIR" --exclude='n8nEventLog*' -czf - . |
		openssl enc -e -salt "${CRYPT_OPTS[@]}" -out "$BACKUP_FILE"
	echo "Daten verschlüsselt gespeichert ($(du -h "$BACKUP_FILE" | cut -f1))."
	output saved true
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
	case "${1:-}" in
	check | restore | start | keepalive | save) "cmd_$1" ;;
	*)
		echo "Aufruf: $0 check|restore|start|keepalive|save" >&2
		exit 2
		;;
	esac
fi
