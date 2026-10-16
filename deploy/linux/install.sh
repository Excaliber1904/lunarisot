#!/usr/bin/env bash
# TibiaOT VPS installer - Canary v3.6.1 (real map; our own engine build when the bundle carries canary-fixes/) +
# login-server + MyAAC website.
# Target: a fresh Ubuntu 24.04 LTS VPS (or newer). Run as root from the unpacked bundle folder:
#
#   sudo bash install.sh --domain play.example.com --email you@example.com
#
# Options:
#   --domain NAME     domain that points (DNS A record) at this server        (required)
#   --email ADDRESS   e-mail for the Let's Encrypt HTTPS certificate. Passing it means you
#                     accept the Let's Encrypt Subscriber Agreement. Omit to skip HTTPS for now.
#   --name NAME       server name shown in the client and website (default: serverName in config-settings.lua)
#   --ip ADDRESS      public IPv4 players connect to             (default: auto-detected)
#   --location CODE   world location shown in the character list  (default: USA)
#   --timezone TZ     server time zone; the daily server save runs at 06:00 in it
#                     (default: America/New_York)
#   --admin-ip LIST   only these addresses may open /admin (comma-separated IPs or CIDR ranges); remembered
#                     for later runs; "--admin-ip none" opens /admin to everyone again (default: no list)
#
# Re-running is safe: existing passwords, database, map and website files are kept. Re-run with
# --email after DNS is pointing here to add HTTPS.

set -euo pipefail

DOMAIN=""
EMAIL=""
SERVER_NAME=""
PUBLIC_IP=""
LOCATION="USA"
TIMEZONE="America/New_York"
ADMIN_IPS="" # empty = keep the remembered list

while [[ $# -gt 0 ]]; do
	case "$1" in
		--domain) DOMAIN="${2:-}"; shift 2 ;;
		--email) EMAIL="${2:-}"; shift 2 ;;
		--name) SERVER_NAME="${2:-}"; shift 2 ;;
		--ip) PUBLIC_IP="${2:-}"; shift 2 ;;
		--location) LOCATION="${2:-}"; shift 2 ;;
		--timezone) TIMEZONE="${2:-}"; shift 2 ;;
		--admin-ip) ADMIN_IPS="${2:-}"; shift 2 ;;
		-h|--help) sed -n '2,22p' "$0"; exit 0 ;;
		*) echo "Unknown option: $1 (see --help)" >&2; exit 2 ;;
	esac
done

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33mWARNING: %s\033[0m\n' "$*"; }
die() { printf '\033[1;31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }

BUNDLE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SETTINGS="$BUNDLE/config-settings.lua" # tracked game settings (rates, world type, branding...), applied to config.lua
[[ -f "$SETTINGS" ]] || die "Bundle incomplete: config-settings.lua missing. Upload and unpack the whole tibiaot-bundle."
if [[ -z "$SERVER_NAME" ]]; then
	SERVER_NAME="$(sed -nE 's/^serverName[[:space:]]*=[[:space:]]*"([^"]*)".*/\1/p' "$SETTINGS" | head -n 1)"
fi

[[ $EUID -eq 0 ]] || die "Run as root: sudo bash install.sh --domain ..."
[[ -n "$DOMAIN" ]] || die "--domain is required (see --help)"
[[ "$DOMAIN" =~ ^[A-Za-z0-9.-]+$ ]] || die "Invalid domain: $DOMAIN"
[[ "$SERVER_NAME" =~ ^[A-Za-z0-9\ _-]{1,30}$ ]] || die "--name may only use letters, digits, spaces, _ and - (max 30)"
[[ "$LOCATION" =~ ^[A-Z]{2,3}$ ]] || die "--location must be a 2-3 letter code like USA or BRA"
[[ -z "$EMAIL" || "$EMAIL" =~ ^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$ ]] || die "Invalid --email"
[[ -f "/usr/share/zoneinfo/$TIMEZONE" ]] || die "Unknown time zone: $TIMEZONE"
[[ -z "$ADMIN_IPS" || "$ADMIN_IPS" == none || "$ADMIN_IPS" =~ ^[0-9A-Fa-f:./]+(,[0-9A-Fa-f:./]+)*$ ]] \
	|| die "--admin-ip takes addresses or ranges separated by commas (e.g. 203.0.113.7,198.51.100.0/24), or none"

# shellcheck source=/dev/null
. /etc/os-release
[[ "${ID:-}" == "ubuntu" ]] || die "This installer supports Ubuntu (found: ${PRETTY_NAME:-unknown})"
dpkg --compare-versions "${VERSION_ID:-0}" ge "24.04" || die "Ubuntu 24.04 or newer required (Canary's Linux build targets 24.04)"

BASE=/opt/tibiaot
SERVER="$BASE/server"
WEB=/var/www/tibiaot
CREDS=/etc/tibiaot/credentials.env
TMP="$(mktemp -d /tmp/tibiaot.XXXXXX)"
trap 'rm -rf "$TMP"' EXIT

CANARY_TAG="v3.6.1"
CANARY_BIN_URL="https://github.com/opentibiabr/canary/releases/download/${CANARY_TAG}/canary-linux-release.zip"
CANARY_BIN_SHA256="6a2b7381a2dc38ce0845bc2eb47e1fc57e29ed161466bff0992b05ef18174799"
MAP_URL="https://github.com/opentibiabr/canary/releases/download/${CANARY_TAG}/otservbr.otbm"
MAP_SHA256="a80de1dda6a9aca3956a9d5b7fb2e0caebb451570d26853fc21beb40d5f31da2"

for f in canary-src.zip login-server/login-server setup/myaac-bootstrap.php setup/backup.sh setup/restore.sh setup/healthcheck.sh website/index.php; do
	[[ -e "$BUNDLE/$f" ]] || die "Bundle incomplete: $f missing. Upload and unpack the whole tibiaot-bundle."
done

gen_password() { python3 -c 'import secrets,string; a=string.ascii_letters+string.digits; print("".join(secrets.choice(a) for _ in range(20)))'; }
sha1() { printf '%s' "$1" | sha1sum | cut -d' ' -f1; }

download() { # url dest sha256
	curl -fL --retry 3 --connect-timeout 15 -o "$2" "$1"
	echo "$3  $2" | sha256sum -c --quiet - || die "Checksum mismatch for $1"
}

# ---------------------------------------------------------------------------
step "Detecting public IP"
if [[ -z "$PUBLIC_IP" ]]; then
	PUBLIC_IP="$(ip -4 route get 1.1.1.1 | awk '{for (i = 1; i <= NF; i++) if ($i == "src") print $(i + 1)}')"
fi
[[ "$PUBLIC_IP" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "Could not detect the public IP; pass --ip"
if [[ "$PUBLIC_IP" =~ ^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.|127\.) ]]; then
	die "Detected $PUBLIC_IP, which is a private address (your provider uses NAT). Re-run with --ip <your public IP>."
fi
echo "Players will connect to $PUBLIC_IP"

# ---------------------------------------------------------------------------
step "Installing packages"
export DEBIAN_FRONTEND=noninteractive
APT_OPTS=(-y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)
apt-get update
apt-get "${APT_OPTS[@]}" upgrade
apt-get "${APT_OPTS[@]}" install --no-install-recommends \
	mariadb-server nginx unzip curl ca-certificates python3 ufw fail2ban unattended-upgrades openssl \
	certbot python3-certbot-nginx \
	php-fpm php-cli php-mysql php-gd php-intl php-zip php-mbstring php-xml php-curl
PHPV="$(php -r 'echo PHP_MAJOR_VERSION . "." . PHP_MINOR_VERSION;')"
PHP_SOCK="/run/php/php${PHPV}-fpm.sock"
echo "PHP $PHPV"

step "System settings (time zone, swap)"
timedatectl set-timezone "$TIMEZONE"
if [[ -z "$(swapon --show --noheadings)" ]]; then
	fallocate -l 2G /swapfile
	chmod 600 /swapfile
	mkswap /swapfile >/dev/null
	swapon /swapfile
	grep -q '^/swapfile ' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
	echo "Added 2 GB swap file"
fi

# ---------------------------------------------------------------------------
step "Credentials"
mkdir -p /etc/tibiaot
chmod 700 /etc/tibiaot
if [[ -f "$CREDS" ]]; then
	# shellcheck source=/dev/null
	. "$CREDS"
	echo "Reusing credentials from $CREDS"
else
	DB_PASSWORD="$(gen_password)"
	ADMIN_PASSWORD="$(gen_password)"
	umask 077
	cat > "$CREDS" <<EOF
# TibiaOT credentials - keep private
DB_NAME=canary
DB_USER=canary
DB_PASSWORD=$DB_PASSWORD
ADMIN_ACCOUNT=admin
ADMIN_EMAIL=@admin
ADMIN_PASSWORD=$ADMIN_PASSWORD
EOF
	umask 022
	echo "Generated new passwords in $CREDS"
fi
# Off-site backup copies (setup/backup.sh, DEPLOY.md "Backups"): the settings file made once and never overwritten
# (empty = off), and the key the copies are encrypted with (made once; the owner keeps a copy off the server)
if [[ ! -f /etc/tibiaot/offsite.conf ]]; then
	cat > /etc/tibiaot/offsite.conf <<'EOF'
# Off-site copies of the daily backups (deploy/DEPLOY.md, "Backups"). Made once by install.sh, never overwritten.
# Empty = off. To turn it on: sudo apt install rclone, make a remote for your storage (sudo rclone config), then put
# "<remote>:<bucket>/<folder>" here, e.g. OFFSITE_REMOTE="r2:lunarisot-backups/vps1". Every copy is encrypted
# with /etc/tibiaot/offsite.key before it leaves the server.
OFFSITE_REMOTE=""
# Off-site copies older than this many days are deleted (0 = keep them all)
OFFSITE_KEEP_DAYS=30
EOF
	chmod 600 /etc/tibiaot/offsite.conf
fi
if [[ ! -s /etc/tibiaot/offsite.key ]]; then
	(umask 077 && openssl rand -base64 48 > /etc/tibiaot/offsite.key)
	echo "Made /etc/tibiaot/offsite.key: keep a copy off the server (password manager); without it the off-site copies can't be read"
fi
# The health check (setup/healthcheck.sh, every minute; DEPLOY.md "Monitoring"): its settings made once and never
# overwritten (the staff webhook stays empty until the owner adds it), the site's name written on every run
if [[ ! -f /etc/tibiaot/monitor.conf ]]; then
	cat > /etc/tibiaot/monitor.conf <<'EOF'
# Health check settings (setup/healthcheck.sh runs every minute; deploy/DEPLOY.md "Monitoring"). Made once by
# install.sh, never overwritten.
# The webhook of a STAFF-only Discord channel (channel settings > Integrations > Webhooks > New Webhook > Copy Webhook
# URL). Never a public channel's and never Canary's discordWebhookURL. Empty = nothing is posted (changes are still
# logged to /var/log/tibiaot-health.log).
STAFF_WEBHOOK=""
# Warn when less than this share of the disk is free
DISK_MIN_FREE_PERCENT=10
# Warn when Canary uses more than this share of the machine's memory
CANARY_MAX_MEMORY_PERCENT=80
# The game ports count as down only after this many seconds (a restart or the 06:00 server save takes 1-3 minutes)
GAME_GRACE_SECONDS=300
EOF
	chmod 600 /etc/tibiaot/monitor.conf
fi
printf '# Written by install.sh on every run\nDOMAIN=%s\n' "$DOMAIN" > /etc/tibiaot/site.env
chmod 600 /etc/tibiaot/site.env

id tibiaot &>/dev/null || useradd --system --home-dir "$BASE" --shell /usr/sbin/nologin tibiaot
usermod -aG tibiaot www-data # the website reads the server's config.lua and XML files
mkdir -p "$BASE"/{server,login-server/logs,setup,backups}

# ---------------------------------------------------------------------------
step "MariaDB"
MEM_MB=$(awk '/MemTotal/ {print int($2 / 1024)}' /proc/meminfo)
POOL_MB=$(( MEM_MB / 8 )); (( POOL_MB < 256 )) && POOL_MB=256; (( POOL_MB > 2048 )) && POOL_MB=2048
cat > /etc/mysql/mariadb.conf.d/60-tibiaot.cnf <<EOF
[mysqld]
# only this machine can reach the database (the firewall does not open 3306 either)
bind-address = 127.0.0.1
# no LOAD DATA LOCAL: a SQL injection could not read the server's files through it
local-infile = 0
character-set-server = utf8mb4
collation-server = utf8mb4_unicode_ci
innodb_buffer_pool_size = ${POOL_MB}M
max_allowed_packet = 64M
EOF
systemctl enable mariadb >/dev/null
systemctl restart mariadb
mariadb <<SQL
CREATE DATABASE IF NOT EXISTS canary CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'canary'@'localhost' IDENTIFIED BY '${DB_PASSWORD}';
CREATE USER IF NOT EXISTS 'canary'@'127.0.0.1' IDENTIFIED BY '${DB_PASSWORD}';
ALTER USER 'canary'@'localhost' IDENTIFIED BY '${DB_PASSWORD}';
ALTER USER 'canary'@'127.0.0.1' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON canary.* TO 'canary'@'localhost';
GRANT ALL PRIVILEGES ON canary.* TO 'canary'@'127.0.0.1';
-- what mysql_secure_installation removes, if this MariaDB has it: anonymous logins and the open test database
DROP USER IF EXISTS ''@'localhost';
DROP USER IF EXISTS ''@'$(hostname)';
DROP DATABASE IF EXISTS test;
FLUSH PRIVILEGES;
SQL

# ---------------------------------------------------------------------------
step "Canary game server ($CANARY_TAG)"
if [[ ! -f "$SERVER/config.lua.dist" ]]; then
	unzip -q "$BUNDLE/canary-src.zip" -d "$TMP/src"
	cp -a "$TMP"/src/*/. "$SERVER/"
	echo "Installed datapack and scripts"
fi
# --- our Canary build (deploy/tests/install-build-check.sh replays this block) ---
# LunarisOT's own Canary (engine chat K, 2026-10-07; deploy/linux/build-canary.sh): v3.6.1 with our engine fixes (the
# bundle's canary-fixes/, in the order of their MANIFEST.sha256), built on this machine as the user tibiaot-build (never
# root), with the approved downloads only (canary-build-downloads.txt). The exe goes in only when its checksum changed;
# the one before stays beside it as canary-before-<its sha256's first 12 digits> (the newest three are kept). A build
# that fails leaves the exe that was there; on a first install that is Canary's official release (the next block), and
# then the server runs WITHOUT our engine fixes: this step says so. The first build took about 7 minutes on the OVH
# server (12 threads, measured 2026-10-07; longer with fewer cores); a re-run with the same bundle builds nothing; a
# changed diff rebuilds what it touches (1 minute for one diff's three files). Nothing of it runs while Canary runs but
# the compiler (niced): the new exe is used from the restart at the end of this installer.
CANARY_ENGINE="" # what runs, for the summary at the end
if [[ -f "$BUNDLE/canary-fixes/MANIFEST.sha256" ]]; then
	for f in build-canary.sh canary-build-downloads.txt; do
		[[ -f "$BUNDLE/$f" ]] || die "Bundle incomplete: $f missing (it goes with canary-fixes/)."
	done
	BUILD_HOME=/var/lib/tibiaot-build
	FIX_COUNT="$(grep -c . "$BUNDLE/canary-fixes/MANIFEST.sha256")"
	step "Our Canary build ($CANARY_TAG and $FIX_COUNT engine fixes)"
	# (patchelf: vcpkg fixes every library's rpath with it, and would download its own without it)
	apt-get "${APT_OPTS[@]}" install --no-install-recommends \
		build-essential cmake ninja-build git pkg-config zip unzip tar curl ca-certificates autoconf automake libtool python3 patchelf
	id tibiaot-build &>/dev/null || useradd --system --home-dir "$BUILD_HOME" --shell /usr/sbin/nologin tibiaot-build
	install -d -o tibiaot-build -g tibiaot-build -m 750 "$BUILD_HOME" "$BUILD_HOME/inputs"
	rm -rf "$BUILD_HOME/inputs/canary-fixes"
	cp -a "$BUNDLE/canary-fixes" "$BUILD_HOME/inputs/canary-fixes"
	cp "$BUNDLE/canary-src.zip" "$BUNDLE/build-canary.sh" "$BUNDLE/canary-build-downloads.txt" "$BUILD_HOME/inputs/"
	chown -R tibiaot-build:tibiaot-build "$BUILD_HOME/inputs"
	# (its own HOME: runuser keeps root's, where vcpkg and git could not write)
	if runuser -u tibiaot-build -- env HOME="$BUILD_HOME" XDG_CACHE_HOME="$BUILD_HOME/.cache" nice -n 19 ionice -c 3 bash "$BUILD_HOME/inputs/build-canary.sh" \
		--src "$BUILD_HOME/inputs/canary-src.zip" --fixes "$BUILD_HOME/inputs/canary-fixes" \
		--downloads "$BUILD_HOME/inputs/canary-build-downloads.txt" --work "$BUILD_HOME/work" | tee "$TMP/canary-build.out"; then
		read -r _ _ BUILT_EXE BUILT_SHA < <(tail -n 1 "$TMP/canary-build.out")
		if [[ -x "${BUILT_EXE:-}" && "$(sha256sum < "$BUILT_EXE" | cut -d' ' -f1)" == "${BUILT_SHA:-}" ]]; then
			OLD_SHA=""
			[[ -f "$SERVER/canary" ]] && OLD_SHA="$(sha256sum < "$SERVER/canary" | cut -d' ' -f1)"
			if [[ "$BUILT_SHA" == "$OLD_SHA" ]]; then
				echo "Our Canary build is installed already (sha256 ${BUILT_SHA:0:16})"
			else
				if [[ -n "$OLD_SHA" ]]; then
					cp -p "$SERVER/canary" "$SERVER/canary-before-${OLD_SHA:0:12}"
					echo "Kept the exe before as $SERVER/canary-before-${OLD_SHA:0:12}"
					# (the newest three)
					find "$SERVER" -maxdepth 1 -type f -name 'canary-before-*' -printf '%T@ %p\n' | sort -rn | tail -n +4 | cut -d' ' -f2- | xargs -r rm -f --
				fi
				# (a new file moved over the old: the running Canary keeps its own until the restart below)
				install -m 755 "$BUILT_EXE" "$SERVER/canary.new"
				mv -f "$SERVER/canary.new" "$SERVER/canary"
				echo "Installed our Canary build (sha256 ${BUILT_SHA:0:16})"
			fi
			CANARY_ENGINE="our build: $CANARY_TAG and $FIX_COUNT engine fixes (sha256 ${BUILT_SHA:0:16})"
		else
			warn "Our Canary build said it finished, but ${BUILT_EXE:-its exe} is not the exe it named. Canary keeps the exe it had."
		fi
	else
		warn "OUR CANARY BUILD FAILED (its last lines above; logs in $BUILD_HOME/work/logs). Canary keeps the exe it had$([[ -x "$SERVER/canary" ]] || printf ': none, so the official release goes in below, WITHOUT our engine fixes'). Fix the cause and run this installer again."
	fi
	if [[ -z "$CANARY_ENGINE" && -x "$SERVER/canary" ]]; then
		CANARY_ENGINE="THE EXE IT HAD (sha256 $(sha256sum < "$SERVER/canary" | cut -c1-16)): our build did not go in this time"
	fi
fi
# --- end of our Canary build ---
if [[ ! -x "$SERVER/canary" ]]; then
	download "$CANARY_BIN_URL" "$TMP/canary-linux.zip" "$CANARY_BIN_SHA256"
	unzip -q "$TMP/canary-linux.zip" -d "$TMP/bin"
	BIN="$(find "$TMP/bin" -type f -name canary -print -quit)"
	[[ -n "$BIN" ]] || die "canary binary not found in release zip"
	install -m 755 "$BIN" "$SERVER/canary"
	echo "Installed canary binary"
	CANARY_ENGINE="CANARY'S OFFICIAL RELEASE $CANARY_TAG, WITHOUT OUR ENGINE FIXES"
fi
[[ -n "$CANARY_ENGINE" ]] || CANARY_ENGINE="the exe already in $SERVER (sha256 $(sha256sum < "$SERVER/canary" | cut -c1-16))"
mkdir -p "$SERVER/data-otservbr-global/world"
if [[ ! -f "$SERVER/data-otservbr-global/world/otservbr.otbm" ]]; then
	echo "Downloading the real map (176 MB)..."
	download "$MAP_URL" "$TMP/otservbr.otbm" "$MAP_SHA256"
	mv "$TMP/otservbr.otbm" "$SERVER/data-otservbr-global/world/otservbr.otbm"
fi

# --- the release's server files (deploy/tests/install-release-check.sh replays this block) ---
# The bundle's server-overrides is the release copy of our server files (the release build chat, 2026-10-07; the
# owner's D101; deploy/release/release-datapack.php): what the release list holds is never in it. Its release-held.txt
# names the held files: one an earlier bundle shipped is moved out of the server (into $BASE/backups/held-<time>/,
# never deleted), so a pause takes effect on a re-run too. OTServBR's own custom map (a trading island, an "Event Room"
# hub and a casino NPC in Thais that real Tibia does not have) is turned off by a '#' before its file names, as on our
# test servers (efbada58), so config-settings.lua's toggleMapCustom = true loads only our own maps (the Hall of Phases,
# D99).
if [[ -d "$BUNDLE/server-overrides" ]]; then
	if [[ -f "$BUNDLE/release-held.txt" ]]; then
		while IFS= read -r rel || [[ -n "$rel" ]]; do
			[[ -n "$rel" ]] || continue
			[[ "$rel" =~ ^[A-Za-z0-9_#-][A-Za-z0-9._#/-]*$ && "$rel" != *..* ]] || die "release-held.txt: not a plain path inside the server: $rel"
		done <"$BUNDLE/release-held.txt"
		HELD_KEEP="$BASE/backups/held-$(date +%Y%m%d-%H%M%S)"
		while IFS= read -r rel || [[ -n "$rel" ]]; do
			[[ -n "$rel" && -e "$SERVER/$rel" ]] || continue
			mkdir -p "$HELD_KEEP/$(dirname "$rel")"
			mv -f "$SERVER/$rel" "$HELD_KEEP/$rel"
			echo "Held by the release list: $rel moved to $HELD_KEEP"
		done <"$BUNDLE/release-held.txt"
	fi
	cp -a "$BUNDLE/server-overrides/." "$SERVER/" # TibiaOT's own scripts on top of Canary's
	echo "Applied TibiaOT server overrides (the release's server files)"
fi
for f in "$SERVER"/data-otservbr-global/world/custom/otservbr-custom*; do
	[[ -e "$f" ]] || continue
	mv -f "$f" "$(dirname "$f")/#$(basename "$f")"
	echo "OTServBR's own custom map turned off: #$(basename "$f")"
done
# --- end of the release's server files ---

[[ -f "$SERVER/config.lua" ]] || cp "$SERVER/config.lua.dist" "$SERVER/config.lua"
set_lua() { # key value
	if grep -qE "^$1[[:space:]]*=" "$SERVER/config.lua"; then
		sed -i -E "s|^$1[[:space:]]*=.*|$1 = $2|" "$SERVER/config.lua"
	else
		echo "$1 = $2" >> "$SERVER/config.lua"
	fi
}
# Game settings first; the host-specific values below (and --name) win over them.
while IFS= read -r line || [[ -n "$line" ]]; do
	[[ "$line" =~ ^([A-Za-z_][A-Za-z0-9_]*)[[:space:]]*=[[:space:]]*(.*[^[:space:]])[[:space:]]*$ ]] || continue
	key="${BASH_REMATCH[1]}" value="${BASH_REMATCH[2]}"
	[[ "$value" != *[\|\&\\]* && "$value" != *--* ]] || die "config-settings.lua: value of $key contains | & \\ or --"
	set_lua "$key" "$value"
done < "$SETTINGS"
echo "Applied game settings from config-settings.lua"
set_lua mysqlHost '"127.0.0.1"'
set_lua mysqlPort 3306
set_lua mysqlUser '"canary"'
set_lua mysqlPass "\"$DB_PASSWORD\""
set_lua mysqlDatabase '"canary"'
set_lua serverName "\"$SERVER_NAME\""
set_lua url "\"https://$DOMAIN/\"" # the server's website (status protocol, website server info)
set_lua ip "\"$PUBLIC_IP\""
set_lua loginProtocolPort 7171
set_lua gameProtocolPort 7172
set_lua statusProtocolPort 7171 # MyAAC always queries status on 7171
set_lua dataPackDirectory '"data-otservbr-global"'
set_lua toggleDownloadMap false
# Real-Tibia fidelity: keep dropped items until the daily server save. (Custom maps: config-settings.lua's
# toggleMapCustom = true loads our own, world/custom/lunaris-*.otbm; OTServBR's own add-on map is off by the '#' before
# its file names, above. Until 2026-10-07 this line set toggleMapCustom false and the Hall of Phases never loaded here:
# the release build chat, D99, D101.)
set_lua toggleSaveIntervalCleanMap false
# In-game store pictures (website/images/store): each player's client downloads them, so this must be the public
# site, never 127.0.0.1. HTTPS when a certificate exists or is requested with --email (logins need it anyway).
if [[ -f "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" || -n "$EMAIL" ]]; then STORE_SCHEME=https; else STORE_SCHEME=http; fi
set_lua coinImagesURL "\"$STORE_SCHEME://$DOMAIN/images/store/\""

ACCOUNTS_TABLE="$(mariadb -N canary -e "SHOW TABLES LIKE 'accounts'")" # fails loudly if the DB is unreachable
if [[ -z "$ACCOUNTS_TABLE" ]]; then
	mariadb canary < "$SERVER/schema.sql"
	echo "Imported Canary schema"
fi
# The schema seeds account 1 as god/god. Replace that well-known password with the generated one.
ADMIN_HASH="$(sha1 "$ADMIN_PASSWORD")"
mariadb canary <<SQL
UPDATE accounts SET name = 'admin', email = '@admin', password = '${ADMIN_HASH}', type = 6 WHERE id = 1;
UPDATE players SET group_id = 6 WHERE id = 7 AND account_id = 1;
SQL

# ---------------------------------------------------------------------------
step "Login server"
install -m 755 "$BUNDLE/login-server/login-server" "$BASE/login-server/login-server"
# requests per address: 30 at once, then 5 a second (the clients' login screen sends 5 at its start, then the login;
# 5/2 refused a quick login). Failed logins are counted on their own (client launch chat, 2026-10-04)
cat > "$BASE/login-server/.env" <<EOF
SERVER_PATH=$SERVER
MYSQL_DBNAME=canary
MYSQL_HOST=127.0.0.1
MYSQL_PORT=3306
MYSQL_USER=canary
MYSQL_PASS=$DB_PASSWORD
ENV_LOG_LEVEL=info
ENV_LOG_FILE=logs/login-server.txt
FAILED_LOGINS_LOG=logs/failed-logins.log
LOGIN_IP=127.0.0.1
LOGIN_HTTP_PORT=8088
LOGIN_GRPC_PORT=9090
RATE_LIMITER_BURST=30
RATE_LIMITER_RATE=5
SERVER_IP=$PUBLIC_IP
SERVER_NAME=$SERVER_NAME
SERVER_PORT=7172
SERVER_LOCATION=$LOCATION
REPORTS_DIR=$BASE/login-server/reports
EOF

cp "$BUNDLE"/setup/*.php "$BASE/setup/"
install -m 755 "$BUNDLE/setup/backup.sh" "$BASE/setup/backup.sh"
install -m 755 "$BUNDLE/setup/restore.sh" "$BASE/setup/restore.sh"
install -m 755 "$BUNDLE/setup/healthcheck.sh" "$BASE/setup/healthcheck.sh"
install -m 755 "$BUNDLE/setup/tibiaot" /usr/local/bin/tibiaot
# Outfit and mount pictures for the website (website/plugins/lunaris-site/lib/Outfit.php draws each look on its first
# view): the drawing tool (tools/creatureimages, Linux build) and the 15.11 client's sprites it draws from.
if [[ -f "$BUNDLE/creatureimages/creatureimages" ]]; then
	install -d -m 755 "$BASE/creatureimages"
	install -m 755 "$BUNDLE/creatureimages/creatureimages" "$BASE/creatureimages/creatureimages"
	rm -rf "$BASE/creatureimages/assets"
	cp -a "$BUNDLE/creatureimages/assets" "$BASE/creatureimages/assets"
	chmod -R a+rX "$BASE/creatureimages/assets"
fi
# Payment keys for the website (plugins/lunaris-payments): made once from the template and never overwritten.
# No payment method is on until the owner fills it in (DEPLOY.md, "Payments").
if [[ ! -f "$BASE/payments.local.php" ]]; then
	cp "$BUNDLE/setup/payments.example.php" "$BASE/payments.local.php"
	echo "Created $BASE/payments.local.php (payments are off until you add keys)"
fi
# Discord bridge settings (website/plugins/lunaris-discord, deploy/DISCORD.md): made once from the template and never
# overwritten; the bridge does nothing until the owner adds the webhook addresses and sets 'enabled' => true.
if [[ ! -f "$BASE/discord.local.php" ]]; then
	cp "$BUNDLE/setup/discord.example.php" "$BASE/discord.local.php"
	echo "Created $BASE/discord.local.php (the Discord bridge is off until you add webhooks)"
fi

# ---------------------------------------------------------------------------
# LunarisOT's own game-login key (client launch chat, 2026-10-04): Canary's shipped key.pem is the public OTServ key
# every OT server shares (anyone holding it could read a recorded login). On the first install this server makes its
# own; its public half (key.pub.txt) goes into the clients: copy it to deploy\keys\game-key-production.txt on the PC
# and build the clients (deploy/DEPLOY.md). Once the bundle carries that file (game-key.pub.txt), a key.pem that does not
# match it stops the install: every client in players' hands would be locked out (restore key.pem from the backups).
step "Game login key"
OT_MODULUS="9B646903B45B07AC956568D87353BD7165139DD7940703B03E6DD079399661B4A837AA60561D7CCB9452FA0080594909882AB5BCA58A1A1B35F8B1059B72B1212611C6152AD3DBB3CFBEE7ADC142A75D3D75971509C321C5C24A5BD51FD460F01B4E15BEB0DE1930528A5D3F15C1E3CBF5C401D6777E10ACAAB33DBE8D5B7FF5"
GAME_KEY="$SERVER/key.pem"
EXPECTED_MODULUS="$(sed -n 's/^hex=//p' "$BUNDLE/game-key.pub.txt" 2>/dev/null | tr -d '\r' || true)"
current_modulus() { openssl rsa -in "$GAME_KEY" -noout -modulus 2>/dev/null | sed 's/^Modulus=//' || true; }
modulus="$(current_modulus)"
if [[ -n "$EXPECTED_MODULUS" && "$modulus" != "$EXPECTED_MODULUS" ]]; then
	die "key.pem is not the game key the clients were built with (a new one would lock out every client players have). Put $GAME_KEY back from the newest secrets backup ($BASE/backups/secrets-*.tar.gz, or the off-site copy on a new VPS: deploy/DEPLOY.md, Restore step 5), then run the installer again"
elif [[ -z "$EXPECTED_MODULUS" && ( -z "$modulus" || "$modulus" == "$OT_MODULUS" ) ]]; then
	(umask 077 && { openssl genrsa -traditional -out "$GAME_KEY.new" 1024 2>/dev/null || openssl genrsa -out "$GAME_KEY.new" 1024 2>/dev/null; }) || die "could not make the game key"
	mv -f "$GAME_KEY.new" "$GAME_KEY"
	modulus="$(current_modulus)"
	echo "Made this server's own game login key"
fi
[[ ${#modulus} -eq 256 && "$modulus" != "$OT_MODULUS" ]] || die "key.pem must be our own 1024-bit RSA key"
openssl rsa -in "$GAME_KEY" -pubout -out "$SERVER/key.pub.pem" 2>/dev/null || die "could not write key.pub.pem"
GAME_KEY_FP="$(printf '%s' "$modulus" | sha256sum | cut -c1-16)"
printf 'hex=%s\ndecimal=%s\nfingerprint=%s\n' "$modulus" "$(python3 -c 'import sys; print(int(sys.argv[1], 16))' "$modulus")" "$GAME_KEY_FP" > "$SERVER/key.pub.txt"
chmod 644 "$SERVER/key.pub.pem" "$SERVER/key.pub.txt"
echo "Game login key fingerprint $GAME_KEY_FP (public half: $SERVER/key.pub.txt)"

# --- ownership (deploy/tests/install-hardening-check.sh replays this block) ---
# The game's own user (tibiaot) owns only what Canary and the login server write: their folders. Everything root runs
# (cron starts setup/backup.sh, restore.sh and healthcheck.sh as root) and the drawing tool PHP runs stay root's, and
# $BASE itself is root's, so a compromised game process can't change them or rename its way around them.
chown -R tibiaot:tibiaot "$SERVER" "$BASE/login-server"
chown root:tibiaot "$BASE"
chmod 750 "$BASE" "$SERVER" "$BASE/login-server"
chown -R root:root "$BASE/setup" "$BASE/backups"
chmod 755 "$BASE/setup"
chmod 700 "$BASE/backups"
if [[ -d "$BASE/creatureimages" ]]; then chown -R root:root "$BASE/creatureimages"; fi
# PHP (www-data, also in the tibiaot group) reads config.lua and the payment and Discord settings; the game doesn't need
# the last two, so they are root's and www-data's only. Canary's RSA key is the game's alone.
chown root:www-data "$BASE/payments.local.php" "$BASE/discord.local.php"
chmod 640 "$SERVER/config.lua" "$BASE/login-server/.env" "$BASE/payments.local.php" "$BASE/discord.local.php"
if [[ -f "$SERVER/key.pem" ]]; then chmod 600 "$SERVER/key.pem"; fi
# --- end of ownership ---

# ---------------------------------------------------------------------------
step "Services"
cat > /etc/systemd/system/tibiaot-canary.service <<EOF
[Unit]
Description=TibiaOT Canary game server
After=network-online.target mariadb.service
Wants=network-online.target
Requires=mariadb.service

[Service]
User=tibiaot
Group=tibiaot
WorkingDirectory=$SERVER
ExecStart=$SERVER/canary
# SIGINT makes Canary kick players, save everything and exit cleanly.
KillSignal=SIGINT
TimeoutStopSec=180
# Restart after crashes and after the daily 06:00 server save (which shuts the server down).
Restart=always
RestartSec=10
LimitNOFILE=65535
LimitCORE=infinity
# No way to gain privileges, its own /tmp, no access to /home and /root (it lives in $SERVER)
NoNewPrivileges=true
PrivateTmp=true
ProtectHome=true

[Install]
WantedBy=multi-user.target
EOF

cat > /etc/systemd/system/tibiaot-login.service <<EOF
[Unit]
Description=TibiaOT login server (client login webservice)
After=network-online.target mariadb.service
Requires=mariadb.service

[Service]
User=tibiaot
Group=tibiaot
WorkingDirectory=$BASE/login-server
ExecStart=$BASE/login-server/login-server
Restart=always
RestartSec=5
NoNewPrivileges=true
PrivateTmp=true
ProtectHome=true

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable tibiaot-canary tibiaot-login >/dev/null
systemctl restart tibiaot-login
# Canary starts after the website step: on startup it exports its monsters into the website's tables.

# ---------------------------------------------------------------------------
step "Website (MyAAC)"
# A first install copies the whole website. A re-run delivers the bundle's new and changed files (plugins, templates,
# pages, system/, admin/, pictures, the Server Info page's SERVER-INFO.md) and never touches what lives only on this
# server: config.local.php, the client downloads (files/), drawn outfit pictures, logs, sessions and caches. Upload
# folders (guild logos, editor and gallery pictures) get the bundle's own files, and uploads are never removed. The
# owner's links in a template's config.ini (the Discord invite, social accounts) are kept once set here. Replaced files
# and files the bundle no longer ships are copied/moved (never deleted) into $BASE/backups/website-<time>/ (kept 30
# days), so a bad update can be put back by hand. Then MyAAC's file caches are cleared (route list, data caches,
# compiled templates), as setup/myaac-clear-cache.php also does below with the database's.
# --- website sync (deploy/tests/install-website-check.sh runs this block on test folders) ---
WEBSITE_OWNER_KEYS="social_discord social_youtube social_tiktok social_instagram social_x"
website_hashes() { # <dir>: "<sha1>  <path>" for every file under it, the paths relative to it
	# (GNU sha1sum writes "<sha1>  ./path"; in binary mode, e.g. Git's bash on Windows, "<sha1> *./path")
	# LunarisOT (Sol T3-02): the folders of website_server_only are left out: sync_website skips them, and the live site
	# changes them while this runs (Twig renames a temp file into its cache); a failed scan now stops the sync
	(cd "$1" && find . \( -path ./files -o -path ./images/outfits -o -path ./system/cache -o -path ./system/logs \
		-o -path ./system/php_sessions \) -prune -o -type f -print0 | xargs -0 -r sha1sum) | sed 's|^\([0-9a-f]\{40\}\) [ *]\./|\1  |'
}
website_merge_ini() { # <bundle config.ini> <installed config.ini> <output>: the bundle's file with the owner's links set here
	awk -v keys="$WEBSITE_OWNER_KEYS" '
		function key_of(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]*=.*$/, "", s); return s }
		BEGIN { n = split(keys, k, " "); for (i = 1; i <= n; i++) own[k[i]] = 1 }
		FILENAME == ARGV[1] { kk = key_of($0); if ((kk in own) && $0 ~ /=[ \t]*"[^"]+"/) set[kk] = $0; next }
		{ kk = key_of($0); if (kk in set) { print set[kk]; done[kk] = 1 } else print }
		END { for (kk in set) if (!(kk in done)) print set[kk] }
	' "$2" "$1" > "$3"
}
website_server_only() { # <path>: files that exist only on this server (never copied, replaced or moved)
	case "$1" in
		config.local.php | install/install.lock | files/* | images/outfits/* | system/cache/* | system/logs/* | system/php_sessions/*) return 0 ;;
	esac
	return 1
}
sync_website() { # <bundle website dir> <installed website dir> <backup dir, made only when something is replaced or moved>
	local src="$1" dst="$2" keep="$3" line rel dir merged new=0 changed=0 removed=0
	local -A have=()
	# LunarisOT: validate both inventories before changing files; process-substitution failures look like EOF.
	local src_hashes dst_hashes
	dst_hashes="$(website_hashes "$dst")" || die "Website: could not hash installed files; website unchanged"
	src_hashes="$(website_hashes "$src")" || die "Website: could not hash release files; website unchanged"
	while IFS= read -r line; do
		[[ -n "$line" ]] || continue
		[[ "$line" == \\* ]] && continue # sha1sum escapes names with a backslash or a newline: none of ours
		have["${line:42}"]="${line:0:40}"
	done <<< "$dst_hashes"
	while IFS= read -r line; do
		[[ -n "$line" ]] || continue
		[[ "$line" == \\* ]] && { warn "Website: skipped a file with an unusual name: $line"; continue; }
		rel="${line:42}"
		website_server_only "$rel" && continue
		dir=.
		[[ "$rel" == */* ]] && dir="${rel%/*}"
		if [[ "$rel" == templates/*/config.ini && -n "${have[$rel]+x}" ]]; then
			merged="$(mktemp)"
			website_merge_ini "$src/$rel" "$dst/$rel" "$merged"
			if cmp -s "$merged" <(awk 1 "$src/$rel"); then
				rm -f "$merged" # nothing of the owner's set here that the bundle lacks: the bundle's file as it is (below)
			else
				if ! cmp -s "$merged" "$dst/$rel"; then
					mkdir -p "$keep/replaced/$dir"
					cp -p "$dst/$rel" "$keep/replaced/$rel"
					cat "$merged" > "$dst/$rel"
					changed=$((changed + 1))
				fi
				rm -f "$merged"
				unset 'have[$rel]'
				continue
			fi
		fi
		if [[ -z "${have[$rel]+x}" ]]; then
			new=$((new + 1))
		elif [[ "${have[$rel]}" != "${line:0:40}" ]]; then
			mkdir -p "$keep/replaced/$dir"
			cp -p "$dst/$rel" "$keep/replaced/$rel"
			changed=$((changed + 1))
		else
			unset 'have[$rel]'
			continue
		fi
		mkdir -p "$dst/$dir"
		cp -p "$src/$rel" "$dst/$rel"
		unset 'have[$rel]'
	done <<< "$src_hashes"
	# what is left was installed before but the bundle no longer ships it: moved out, except this server's own files
	for rel in "${!have[@]}"; do
		website_server_only "$rel" && continue
		case "$rel" in images/guilds/* | images/editor/* | images/gallery/*) continue ;; esac # uploads
		dir=.
		[[ "$rel" == */* ]] && dir="${rel%/*}"
		mkdir -p "$keep/removed/$dir"
		mv "$dst/$rel" "$keep/removed/$rel"
		(cd "$dst" && rmdir -p --ignore-fail-on-non-empty "$dir" 2>/dev/null) || true # folders left empty
		removed=$((removed + 1))
	done
	if ((changed + removed > 0)); then
		echo "Website: $new new, $changed changed, $removed removed (the old copies in $keep)"
	else
		echo "Website: $new new, 0 changed, 0 removed"
	fi
}
clear_website_cache() { # <installed website dir>: MyAAC's file caches (route list, data caches, compiled templates)
	local cache="$1/system/cache"
	[[ -d "$cache" ]] || return 0
	rm -f "$cache/route.cache" "$cache"/myaac_*
	find "$cache/twig" "$cache/signatures" -mindepth 1 ! -name index.html -delete 2>/dev/null || true
}
# --- end of website sync ---
if [[ ! -f "$WEB/index.php" ]]; then
	mkdir -p "$WEB"
	cp -a "$BUNDLE/website/." "$WEB/"
	echo "Installed website files"
else
	sync_website "$BUNDLE/website" "$WEB" "$BASE/backups/website-$(date +%Y%m%d-%H%M%S)"
	clear_website_cache "$WEB"
fi
find "$BASE/backups" -maxdepth 1 -type d -name 'website-*' -mtime +30 -exec rm -rf {} + # old update copies
rm -f "$WEB/login.php" # clients must use the login server, never MyAAC's login.php
mkdir -p "$WEB"/system/{cache,logs,php_sessions} "$WEB"/images/{guilds,editor,gallery,outfits} "$WEB/files" "$WEB"/files/update/{objects,lists,stable}

HTTPS=no
if [[ -f "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" ]]; then
	HTTPS=yes
fi

write_site() { # scheme
	TIBIAOT_WEB="$WEB" TIBIAOT_SERVER="$SERVER" TIBIAOT_SITE_URL="$1://$DOMAIN" TIBIAOT_TIMEZONE="$TIMEZONE" \
	TIBIAOT_DB_HOST=127.0.0.1 TIBIAOT_DB_NAME=canary TIBIAOT_DB_USER=canary TIBIAOT_DB_PASSWORD="$DB_PASSWORD" \
		php "$BASE/setup/myaac-bootstrap.php"
	TIBIAOT_WEB="$WEB" php "$BASE/setup/myaac-clear-cache.php" >/dev/null || true
	chown -R root:www-data "$WEB"
	find "$WEB" -type d -exec chmod 755 {} +
	find "$WEB" -type f -exec chmod 644 {} +
	chmod 640 "$WEB/config.local.php"
	chown -R www-data:www-data "$WEB"/system/{cache,logs,php_sessions} "$WEB"/images/{guilds,editor,gallery,outfits}
}
write_site "$([[ $HTTPS == yes ]] && echo https || echo http)"

# The admin panel's allow-list (--admin-ip), remembered in /etc/tibiaot/admin-ips for later runs.
ADMIN_IPS_FILE=/etc/tibiaot/admin-ips
if [[ "$ADMIN_IPS" == none ]]; then
	rm -f "$ADMIN_IPS_FILE"
elif [[ -n "$ADMIN_IPS" ]]; then
	tr ',' '\n' <<<"$ADMIN_IPS" > "$ADMIN_IPS_FILE"
fi
ADMIN_ALLOW=""
if [[ -s "$ADMIN_IPS_FILE" ]]; then
	while IFS= read -r ip; do
		if [[ "$ip" =~ ^[0-9A-Fa-f:./]+$ ]]; then ADMIN_ALLOW+="		allow $ip;"$'\n'; fi
	done < "$ADMIN_IPS_FILE"
	ADMIN_ALLOW+="		deny all;"$'\n'
	echo "Admin panel open only to: $(paste -sd ' ' "$ADMIN_IPS_FILE")"
fi

# The nginx site, written on every run so a re-run brings every change to an installed server (certbot only fetches
# the certificate, with --webroot, and never edits this file). With a certificate, HTTP only redirects to HTTPS.
# PHP runs only at MyAAC's entry points (setup/php-router.php has the same list): any other .php file, e.g. one
# uploaded into images/, answers 404 and never runs. nginx sends the basic security headers on everything and hides
# PHP's copies so each comes once; the Content-Security-Policy comes from PHP (website/plugins/lunaris-security).
mkdir -p /var/www/letsencrypt
# --- nginx site (deploy/tests/install-nginx-check.sh runs from here to the end of write_nginx) ---
# Behind Cloudflare's proxy every visitor arrives from a Cloudflare address: MyAAC's login lock, the rate limits,
# --admin-ip and fail2ban would all see Cloudflare (one visitor's wrong passwords would lock out thousands). nginx
# takes the visitor's real address from CF-Connecting-IP, but only on requests from Cloudflare's own ranges, so nobody
# can fake it by sending the header directly, and without Cloudflare nothing changes. The list is read from Cloudflare
# on every run; the copy below (www.cloudflare.com/ips-v4 and ips-v6, read 2026-10-04) is used when it can't be.
CF_IPS_KNOWN=(
	173.245.48.0/20 103.21.244.0/22 103.22.200.0/22 103.31.4.0/22 141.101.64.0/18 108.162.192.0/18 190.93.240.0/20
	188.114.96.0/20 197.234.240.0/22 198.41.128.0/17 162.158.0.0/15 104.16.0.0/13 104.24.0.0/14 172.64.0.0/13
	131.0.72.0/22 2400:cb00::/32 2606:4700::/32 2803:f800::/32 2405:b500::/32 2405:8100::/32 2a06:98c0::/29 2c0f:f248::/32
)
cloudflare_ranges() { # one range per line: Cloudflare's current list, or the copy above
	local list
	list="$( { curl -fsS -m 10 https://www.cloudflare.com/ips-v4; echo; curl -fsS -m 10 https://www.cloudflare.com/ips-v6; } 2>/dev/null \
		| tr -d '\r' | grep -E '^[0-9a-fA-F:.]+/[0-9]{1,3}$' || true)"
	if (($(grep -c '\.' <<<"$list" || true) >= 10 && $(grep -c ':' <<<"$list" || true) >= 5)); then
		printf '%s\n' "$list"
	else
		printf '%s\n' "${CF_IPS_KNOWN[@]}"
	fi
}
CF_REAL_IP="$(cloudflare_ranges | sed 's/^/set_real_ip_from /; s/$/;/')"
write_nginx() {
	local listen tls_lines hsts acme redirect_server default_server php
	acme="location ^~ /.well-known/acme-challenge/ { root /var/www/letsencrypt; default_type text/plain; }"
	php="include snippets/fastcgi-php.conf;
			fastcgi_pass unix:$PHP_SOCK;
			fastcgi_read_timeout 240;
			fastcgi_hide_header X-Powered-By;
			fastcgi_hide_header X-Content-Type-Options;
			fastcgi_hide_header X-Frame-Options;
			fastcgi_hide_header Referrer-Policy;
			fastcgi_hide_header Permissions-Policy;"
	if [[ $HTTPS == yes ]]; then
		listen="listen 443 ssl http2;
	listen [::]:443 ssl http2;"
		tls_lines="ssl_certificate /etc/letsencrypt/live/$DOMAIN/fullchain.pem;
	ssl_certificate_key /etc/letsencrypt/live/$DOMAIN/privkey.pem;
	ssl_protocols TLSv1.2 TLSv1.3;
	ssl_prefer_server_ciphers off;
	ssl_session_cache shared:TibiaOTSSL:10m;
	ssl_session_timeout 1d;
	ssl_session_tickets off;"
		hsts='add_header Strict-Transport-Security "max-age=31536000" always;'
		redirect_server="server {
	listen 80;
	listen [::]:80;
	server_name $DOMAIN;
	server_tokens off;
	access_log /var/log/nginx/access.log tibiaot;
	$acme
	location / { return 301 https://\$host\$request_uri; }
}
"
		acme=""
		# any other name (www., the bare IP, scanners) goes to the site's own name; unknown names over TLS are refused
		default_server="server {
	listen 80 default_server;
	listen [::]:80 default_server;
	server_name _;
	server_tokens off;
	access_log /var/log/nginx/access.log tibiaot;
	return 301 https://$DOMAIN\$request_uri;
}
server {
	listen 443 ssl http2 default_server;
	listen [::]:443 ssl http2 default_server;
	server_name _;
	server_tokens off;
	ssl_reject_handshake on;
}
"
	else
		listen="listen 80;
	listen [::]:80;"
		tls_lines=""
		hsts=""
		redirect_server=""
		default_server="server {
	listen 80 default_server;
	listen [::]:80 default_server;
	server_name _;
	server_tokens off;
	access_log /var/log/nginx/access.log tibiaot;
	return 301 http://$DOMAIN\$request_uri;
}
"
	fi
	cat > /etc/nginx/sites-available/tibiaot <<EOF
# Written by deploy/linux/install.sh on every run: change install.sh, not this file.

# The access log never keeps a password-reset code, an e-mail confirmation code or a payment return's token (client
# launch chat's findings (18): the lost-account link's code landed in the log): those addresses are logged without
# their code, and every referrer without its query (a page's own pictures would send the code along as their referrer).
# Nor what the sign-up's live checks send (Astra review 03, A-02: e-mail addresses, and passwords from pages still in a
# browser's cache from before the checks sent them by POST): /tools/validate.php is logged without its query.
map \$request_uri \$tibiaot_log_uri {
	"~^(?<tibiaot_log_path>/(index\.php/)?(account/lost|coins/return)[^?]*)\?" "\$tibiaot_log_path?(hidden)";
	"~^(?<tibiaot_log_tool>/tools/validate\.php)\?" "\$tibiaot_log_tool?(hidden)";
	"~^(?<tibiaot_log_verify>/(index\.php/)?account/confirm-email)/" "\$tibiaot_log_verify/(hidden)";
	"~^/(index\.php)?\?(.*&)?subtopic=lostaccount" "/?subtopic=lostaccount&(hidden)";
	default \$request_uri;
}
map \$http_referer \$tibiaot_log_referer {
	"~^(?<tibiaot_log_referer_verify>[^?]*/account/confirm-email)/" "\$tibiaot_log_referer_verify/(hidden)";
	"~^(?<tibiaot_log_referer_path>[^?]*)\?" "\$tibiaot_log_referer_path?(hidden)";
	default \$http_referer;
}
log_format tibiaot '\$remote_addr - \$remote_user [\$time_local] "\$request_method \$tibiaot_log_uri \$server_protocol" '
	'\$status \$body_bytes_sent "\$tibiaot_log_referer" "\$http_user_agent"';

# The visitor's real address behind Cloudflare: from CF-Connecting-IP, on requests from Cloudflare's ranges only
${CF_REAL_IP:-}
real_ip_header CF-Connecting-IP;

# Every other host name (www., the bare IP, scanners) is sent to $DOMAIN: the site's pictures and its
# Content-Security-Policy work under that name only (Phase 5 finding (20)); unknown names over TLS are refused.
${default_server}

# Rate limits per visitor address (the account pages count POSTs only; the game client's login has its own limit in
# the login server; MyAAC itself locks an address after 5 wrong passwords for 30 minutes).
map "\$request_method:\$request_uri" \$tibiaot_login_key {
	"~^POST:/(index\.php/)?account/(manage|login|lost)" \$binary_remote_addr;
	"~^POST:/(index\.php)?\?(.*&)?subtopic=(accountmanagement|lostaccount)" \$binary_remote_addr;
	default "";
}
map "\$request_method:\$request_uri" \$tibiaot_create_key {
	"~^POST:/(index\.php/)?account/create" \$binary_remote_addr;
	"~^POST:/(index\.php)?\?(.*&)?subtopic=createaccount" \$binary_remote_addr;
	default "";
}
map \$request_uri \$tibiaot_captcha_key {
	"~^/captcha/challenge" \$binary_remote_addr;
	default "";
}
# /suggest-name: a character name idea for the sign-up and Create Character (website/plugins/lunaris-site/lib/NameIdeas.php,
# which also allows each session 40 per 10 minutes)
map \$request_uri \$tibiaot_names_key {
	"~^/(index\.php/)?suggest-name" \$binary_remote_addr;
	default "";
}
# /outfit draws an outfit picture the first time a look is shown (website/plugins/lunaris-site/lib/Outfit.php); drawn
# pictures are plain files under /images/outfits/ and not limited
map \$request_uri \$tibiaot_outfit_key {
	"~^/outfit" \$binary_remote_addr;
	default "";
}
limit_req_zone \$tibiaot_login_key zone=tibiaot_login:10m rate=20r/m;
limit_req_zone \$tibiaot_create_key zone=tibiaot_create:10m rate=4r/m;
limit_req_zone \$tibiaot_captcha_key zone=tibiaot_captcha:10m rate=30r/m;
limit_req_zone \$tibiaot_names_key zone=tibiaot_names:10m rate=30r/m;
limit_req_zone \$tibiaot_outfit_key zone=tibiaot_outfit:10m rate=300r/m;
limit_req_zone \$binary_remote_addr zone=tibiaot_admin:10m rate=120r/m;
# the game clients' login webservice (/login.php): an outer limit per address; the login server counts failed logins
limit_req_zone \$binary_remote_addr zone=tibiaot_gamelogin:10m rate=120r/m;
# the Lunaris Client's problem reports (/client-report): an outer limit per address; the login server keeps its own
limit_req_zone \$binary_remote_addr zone=tibiaot_reports:10m rate=10r/m;

${redirect_server}server {
	$listen
	server_name $DOMAIN;
	$tls_lines
	root $WEB;
	index index.php;
	client_max_body_size 10M;
	server_tokens off;
	limit_req_status 429;
	access_log /var/log/nginx/access.log tibiaot;

	# Compression for the theme's text files (lunaris.css, the night scene's SVG layers, scripts); the pictures (WebP,
	# PNG, GIF) are compressed already, and nginx compresses HTML by default.
	gzip on;
	gzip_vary on;
	gzip_comp_level 5;
	gzip_min_length 1024;
	gzip_types text/css application/javascript text/javascript image/svg+xml text/plain;

	add_header X-Content-Type-Options "nosniff" always;
	add_header X-Frame-Options "SAMEORIGIN" always;
	add_header Referrer-Policy "strict-origin-when-cross-origin" always;
	add_header Permissions-Policy "camera=(), microphone=(), geolocation=(), usb=(), payment=()" always;
	$hsts
	$acme

	# Game client login webservice -> login-server (overwrite forwarding headers so they can't be spoofed). Its refusals
	# are HTTP 200 in the login error format (client launch chat, 2026-10-04): any other status made the clients' C++
	# login send the e-mail and password again over plain HTTP. Small requests only.
	location = /login.php {
		limit_req zone=tibiaot_gamelogin burst=40 nodelay;
		client_max_body_size 16k;
		error_page 413 429 = @tibiaot_login_busy;
		proxy_pass http://127.0.0.1:8088/login.php;
		proxy_set_header Host \$host;
		proxy_set_header X-Real-IP \$remote_addr;
		proxy_set_header X-Forwarded-For \$remote_addr;
		proxy_set_header X-Forwarded-Proto \$scheme;
	}
	location @tibiaot_login_busy {
		default_type application/json;
		return 200 '{"errorCode":30,"errorMessage":"Too many requests from your connection. Please wait a moment, then try again."}';
	}

	# The Lunaris Client's problem reports -> login-server (client launch chat, 2026-10-04; modules/client_reports): a
	# player sends one only by choice, a crash's with its minidump (2 MB at most); the login server also limits each
	# address and keeps them 90 days (REPORTS_DIR). No access log line: a report never keeps its sender's address
	# (deploy/PLAYER-REPORTS.md; security review 2026-10-04)
	location = /client-report {
		access_log off;
		limit_req zone=tibiaot_reports burst=5 nodelay;
		client_max_body_size 2m;
		error_page 413 429 = @tibiaot_report_busy;
		proxy_pass http://127.0.0.1:8088/client-report;
		proxy_set_header Host \$host;
		proxy_set_header X-Real-IP \$remote_addr;
		proxy_set_header X-Forwarded-For \$remote_addr;
		proxy_set_header X-Forwarded-Proto \$scheme;
	}
	location @tibiaot_report_busy {
		default_type application/json;
		return 200 '{"errorMessage":"Too many reports from your connection. Please try again later."}';
	}

	# Keep MyAAC internals, secrets and version-revealing files private.
	location ~ ^/(system|vendor|install)(/|\$) { return 404; }
	location = /config.local.php { return 404; }
	location ~ /\.(ht|git) { return 404; }
	location ~ \.(md|json|dist|sql|lock|log)\$ { return 404; }

	# Client download (not /downloads/, which is MyAAC's Downloads page).
	location /files/ { try_files \$uri =404; }
	# The Lunaris Client's update feed (deploy/ltc/release-update.ps1; client launch chat, 2026-10-04): its release and
	# lists are .json, which the rule above hides, so a ^~ prefix (no regex location is tried after it). The signed
	# release is asked for at every start and never kept; the lists and objects are named by their SHA-256 and kept for good
	location ^~ /files/update/ {
		expires max;
		try_files \$uri =404;
		location ~ /release\.json\$ { expires epoch; try_files \$uri =404; }
	}

	# The site's own pictures (the night scene, the moon, item and creature sprites, drawn outfits) and the theme's
	# fonts and stylesheets: kept by browsers for a week (a stylesheet's address carries its change time, so a new one
	# reaches visitors at once). Uploaded guild logos are left out (a new logo keeps its file name).
	location ~* ^/(images/(lunaris|items|monsters|outfits|store|payments)|templates/[a-z0-9_-]+)/.+\.(png|gif|jpe?g|webp|svg|ico|ttf|css)\$ {
		expires 7d;
		try_files \$uri =404;
	}

	# The admin panel: rate-limited, and only from --admin-ip addresses when a list is set.
	location ^~ /admin {
${ADMIN_ALLOW}		limit_req zone=tibiaot_admin burst=60 nodelay;
		location ~ ^/admin/(index\.php|tools/[a-z_]+\.php)\$ {
			$php
		}
		location ~ \.php\$ { return 404; }
		try_files \$uri \$uri/ /admin/index.php?\$query_string;
	}

	location / {
		try_files \$uri \$uri/ /index.php?\$query_string;
	}

	location ~ ^/(index\.php|tools/(validate|generate_account_number|status)\.php|tools/signature/index\.php|templates/[a-z0-9_-]+/headline\.php)\$ {
		limit_req zone=tibiaot_login burst=10 nodelay;
		limit_req zone=tibiaot_create burst=3 nodelay;
		limit_req zone=tibiaot_captcha burst=10 nodelay;
		limit_req zone=tibiaot_names burst=10 nodelay;
		limit_req zone=tibiaot_outfit burst=150 nodelay;
		$php
	}
	location ~ \.php\$ { return 404; }
}
EOF
	ln -sf /etc/nginx/sites-available/tibiaot /etc/nginx/sites-enabled/tibiaot
	rm -f /etc/nginx/sites-enabled/default
	nginx -t
} # end of write_nginx (deploy/tests/install-nginx-check.sh cuts the function up to this line)
write_nginx
systemctl restart "php${PHPV}-fpm" # picks up the www-data -> tibiaot group membership
systemctl reload nginx

systemctl restart tibiaot-canary # saves and restarts if it was already running (re-runs)

cat > /etc/cron.d/tibiaot <<EOF
# MyAAC scheduled tasks
* * * * * www-data /usr/bin/php $WEB/aac cronjob >> $WEB/system/logs/cron.log 2>&1
# Daily database, secrets and uploaded pictures backup right after the 06:00 server save (kept 14 days in
# $BASE/backups; off-site copies when /etc/tibiaot/offsite.conf names a destination); the result in
# $BASE/backups/last-backup.status
20 6 * * * root $BASE/setup/backup.sh >/dev/null 2>&1
# Restore drill every Monday: the newest backup restored into the scratch database tibiaot_restore_drill, dumped again,
# compared and dropped (the game keeps running); the result in $BASE/backups/restore-drill.log
40 6 * * 1 root $BASE/setup/restore.sh --drill latest > $BASE/backups/restore-drill.log 2>&1
# Discord bridge (deploy/DISCORD.md): every minute, only when its settings file exists; one line per post
* * * * * www-data [ -f $BASE/discord.local.php ] && /usr/bin/php $WEB/plugins/lunaris-discord/bridge.php --once >> $WEB/system/logs/discord.log 2>&1
# Health check every minute: game ports, login server, website, MariaDB, disk, Canary's memory, backups; a problem and
# its recovery go once to the staff Discord webhook in /etc/tibiaot/monitor.conf (empty until the owner sets it)
* * * * * root $BASE/setup/healthcheck.sh >/dev/null 2>&1
EOF
cat > /etc/logrotate.d/tibiaot-health <<EOF
/var/log/tibiaot-health.log {
	monthly
	rotate 12
	compress
	missingok
	notifempty
}
EOF
cat > /etc/logrotate.d/tibiaot-discord <<EOF
$WEB/system/logs/discord.log {
	weekly
	rotate 8
	compress
	missingok
	notifempty
	copytruncate
}
EOF
# the login server's logs (every request's address, the failed logins fail2ban reads): 4 weeks, then gone (security
# review, 2026-10-04: they grew for good). The folder is the game user's, so logrotate works as that user.
cat > /etc/logrotate.d/tibiaot-login <<EOF
$BASE/login-server/logs/login-server.txt $BASE/login-server/logs/failed-logins.log {
	su tibiaot tibiaot
	weekly
	rotate 4
	compress
	delaycompress
	missingok
	notifempty
	copytruncate
}
EOF

# ---------------------------------------------------------------------------
step "Firewall and updates"
# Only SSH, the website (80, 443) and the game (7171 login and status, 7172 game) are open; everything else that comes
# in is dropped (MariaDB 3306, the login server's 8088 and 9090 listen on 127.0.0.1 anyway). SSH's own settings are
# left alone (DEPLOY.md "Security": the recommended changes, done by hand).
SSH_PORTS="$(sshd -T 2>/dev/null | awk '$1 == "port" {print $2}' | sort -u)"
[[ -n "$SSH_PORTS" ]] || SSH_PORTS=22
ufw default deny incoming >/dev/null
ufw default allow outgoing >/dev/null
for p in $SSH_PORTS; do ufw allow "$p/tcp" >/dev/null; done
for p in 80 443 7171 7172; do ufw allow "$p/tcp" >/dev/null; done
ufw --force enable >/dev/null
ufw status verbose | sed -n '1,24p'
# fail2ban: SSH password guessing, and addresses that keep hitting nginx's rate limits (login, sign-up, robot check,
# admin; nginx logs the real address, also behind Cloudflare). Written on every run.
cat > /etc/fail2ban/jail.d/tibiaot.conf <<'EOF'
# Written by deploy/linux/install.sh on every run: change install.sh, not this file.
[sshd]
enabled = true

[nginx-limit-req]
enabled = true
port = http,https
logpath = /var/log/nginx/error.log
maxretry = 10
findtime = 10m
bantime = 1h
EOF
# The game login's failed logins (client launch chat, 2026-10-04; security review 2026-10-04). The login server writes
# them into a file of their own, one line per failed login ("<time> failed-login <address>", from the parsed address
# alone, never request text, an e-mail, a password or a token): the main log could carry request text that imitated a
# failed login of any address and got it banned. The login server already makes failed logins wait (per address, per
# account, per account from all addresses), so this jail is the slow outer ring: 20 failures in an hour bans the
# address from the website and the login for an hour, never from the game ports (a household or a carrier's shared
# address must not lose the game for one person's typing). Cloudflare's ranges are never banned. Behind Cloudflare the
# website ban can't take hold (requests come from Cloudflare's addresses); the login server's own waits still do.
cat >> /etc/fail2ban/jail.d/tibiaot.conf <<EOF

[tibiaot-login]
enabled = true
port = http,https
filter = tibiaot-login
logpath = $BASE/login-server/logs/failed-logins.log
maxretry = 20
findtime = 1h
bantime = 1h
ignoreip = 127.0.0.1/8 ::1 $(cloudflare_ranges | tr '\n' ' ')
EOF
cat > /etc/fail2ban/filter.d/tibiaot-login.conf <<'EOF'
# Written by deploy/linux/install.sh on every run: change install.sh, not this file.
[Definition]
datepattern = {^LN-BEG}%%Y-%%m-%%d %%H:%%M:%%S
failregex = ^\s*failed-login <HOST>\s*$
ignoreregex =
EOF
# (fail2ban won't start a jail whose file is missing: the login server makes it at its first failed login)
[[ -f "$BASE/login-server/logs/failed-logins.log" ]] || install -o tibiaot -g tibiaot -m 640 /dev/null "$BASE/login-server/logs/failed-logins.log"
systemctl enable fail2ban >/dev/null
systemctl restart fail2ban || warn "fail2ban did not start. Check: sudo fail2ban-client status; journalctl -u fail2ban -n 50"
# Security updates every day (Ubuntu's unattended-upgrades; no automatic reboots: DEPLOY.md "Day to day")
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF
# needrestart restarts services that use an updated library; never the game server (it would kick every player in the
# middle of the day): Canary picks the update up at the 06:00 server save restart
mkdir -p /etc/needrestart/conf.d
cat > /etc/needrestart/conf.d/tibiaot.conf <<'EOF'
# Written by deploy/linux/install.sh: Canary restarts by itself every day at the 06:00 server save
$nrconf{override_rc}{qr(^tibiaot-canary)} = 0;
EOF

# ---------------------------------------------------------------------------
step "HTTPS certificate"
DNS_IP="$(getent ahostsv4 "$DOMAIN" | awk 'NR == 1 {print $1}' || true)"
RENEWAL_CONF="/etc/letsencrypt/renewal/$DOMAIN.conf"
if [[ $HTTPS == yes ]]; then
	echo "Certificate already present."
	# A certificate from an older install renews through certbot's nginx plugin, which edits the site file: switch
	# its renewal to webroot (the site file is ours, rewritten above).
	if [[ -f "$RENEWAL_CONF" ]] && grep -Eq '^(authenticator|installer) = nginx' "$RENEWAL_CONF"; then
		certbot reconfigure --cert-name "$DOMAIN" --webroot -w /var/www/letsencrypt --deploy-hook "systemctl reload nginx" --non-interactive \
			|| warn "Could not switch the certificate's renewal to webroot. Check: certbot renew --dry-run"
	fi
elif [[ -z "$EMAIL" ]]; then
	warn "No --email given: HTTPS skipped. The game client needs https://$DOMAIN/login.php, so re-run with --email before players connect."
elif [[ "$DNS_IP" != "$PUBLIC_IP" ]]; then
	warn "$DOMAIN resolves to '${DNS_IP:-nothing}', not $PUBLIC_IP. Point the DNS A record here, wait a few minutes, then re-run this installer with the same options."
else
	# webroot: certbot only answers the check from /var/www/letsencrypt and never edits nginx; renewals reload nginx
	certbot certonly --webroot -w /var/www/letsencrypt -d "$DOMAIN" --non-interactive --agree-tos -m "$EMAIL" \
		--deploy-hook "systemctl reload nginx"
	HTTPS=yes
	write_site https
	write_nginx
	systemctl reload nginx
fi

# ---------------------------------------------------------------------------
step "Checks"
for s in mariadb tibiaot-login tibiaot-canary nginx "php${PHPV}-fpm"; do
	printf '  %-18s %s\n' "$s" "$(systemctl is-active "$s")"
done
echo "  Waiting for the game server to load the map..."
game_port_open() { [[ "$(ss -ltnH)" == *":7172 "* ]]; }
for _ in $(seq 1 300); do
	game_port_open && break
	sleep 1
done
game_port_open || die "Canary did not start. Check: journalctl -u tibiaot-canary -n 100"

SCHEME="$([[ $HTTPS == yes ]] && echo https || echo http)"
LOGIN_JSON="$(printf '{"type":"login","email":"@admin","password":"%s"}' "$ADMIN_PASSWORD")"
LOGIN_REPLY="$(curl -sS -X POST -H 'Content-Type: application/json' --data-binary @- \
	--resolve "$DOMAIN:80:127.0.0.1" --resolve "$DOMAIN:443:127.0.0.1" \
	"$SCHEME://$DOMAIN/login.php" <<<"$LOGIN_JSON" || true)"
if [[ "$LOGIN_REPLY" == *'"sessionkey"'* ]]; then
	echo "  Login webservice ($SCHEME://$DOMAIN/login.php): OK"
else
	warn "Login webservice check failed. Check: journalctl -u tibiaot-login -n 50"
fi
# (the password through stdin, never on a command line; the session comes from the login server, as the clients get it)
printf '%s' "$ADMIN_PASSWORD" | php "$BASE/setup/test-game-login.php" '@admin' - 'GOD' 127.0.0.1 7172 || warn "Game login test failed. Check: journalctl -u tibiaot-canary -n 100"

"$BASE/setup/backup.sh" && echo "  First database backup written to $BASE/backups"

cat <<EOF

=====================================================================
 TibiaOT is installed.

 Website:        $SCHEME://$DOMAIN
 Admin panel:    $SCHEME://$DOMAIN/admin/
 Client login:   $SCHEME://$DOMAIN/login.php   (build the client with this domain)
 Game server:    $PUBLIC_IP:7172
 Engine:         $CANARY_ENGINE
 Game key:       fingerprint $GAME_KEY_FP. Copy $SERVER/key.pub.txt to the PC as
                 deploy\keys\game-key-production.txt, then build the clients (DEPLOY.md, step 4:
                 The game login key)

 Admin account:  admin  (in the game client use: @admin)
 Password:       $ADMIN_PASSWORD
 All credentials are stored in $CREDS (root only).

 Manage:         tibiaot status | start | stop | restart | logs | backup
=====================================================================
EOF
