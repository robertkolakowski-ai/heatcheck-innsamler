#!/usr/bin/env bash
# Setter opp innsamleren på VPS-en. Kjøres som root, og kan kjøres på nytt.
#
#   bash oppsett.sh
#
# Hemmeligheten hentes fra /etc/heatcheck.env på samme maskin og skrives aldri
# til skjermen. Innsamleren får bare den og adressen, ikke databasenøkkelen.
set -euo pipefail

KILDE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MAPPE=/opt/innsamler
MILJO=/etc/innsamler.env
APPMILJO=/etc/heatcheck.env
REPO=https://github.com/robertkolakowski-ai/heatcheck-innsamler.git
URL=https://heat.kolakowski.no/api/snapshot-trigger

# git feiler hvis brukeren innsamler ikke kan lese mappa vi står i, f.eks. /root.
cd /

[ "$(id -u)" = 0 ] || { echo "Må kjøres som root." >&2; exit 1; }
[ -x /usr/bin/git ] || { echo "Mangler /usr/bin/git." >&2; exit 1; }
/usr/bin/node -e 'const [a,b]=process.versions.node.split(".").map(Number); process.exit(a>22||(a===22&&b>=6)?0:1)' \
  || { echo "Trenger /usr/bin/node v22.6 eller nyere." >&2; exit 1; }

id innsamler >/dev/null 2>&1 \
  || useradd --system --home-dir "$MAPPE" --no-create-home --shell /usr/sbin/nologin innsamler

if [ ! -d "$MAPPE/.git" ]; then
  install -d -o innsamler -g innsamler "$MAPPE"
  runuser -u innsamler -- git clone --quiet --branch main "$REPO" "$MAPPE"
fi

if [ ! -e "$MILJO" ]; then
  hemmelighet="$(sed -n 's/^SNAPSHOT_INN_SECRET=//p' "$APPMILJO" | tail -n 1)"
  [ -n "$hemmelighet" ] || { echo "SNAPSHOT_INN_SECRET mangler i $APPMILJO." >&2; exit 1; }
  (umask 077; printf 'SNAPSHOT_PROXY_URL=%s\nSNAPSHOT_PROXY_SECRET=%s\n' "$URL" "$hemmelighet" > "$MILJO")
fi

install -m 644 "$KILDE"/innsamler-*.service "$KILDE"/innsamler-*.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now innsamler-oppdater.timer innsamler-observasjon.timer innsamler-snapshot.timer
systemctl list-timers 'innsamler-*' --no-pager
