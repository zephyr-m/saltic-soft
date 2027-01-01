#!/usr/bin/env bash
# Выпуск программ: release.sh <мажор.минор.патч> — собрать папки (tools/pack), архивы, подписанный
# список apps.json для tarantul. Ключ — PEM Ed25519 в RELEASE_KEY; он обязан быть парой
# открытому ключу KEY из soft/development/tarantul/offer.saltic, иначе выпуска нет.
set -euo pipefail
cd "$(dirname "$0")/.."

number="$1"
apps=(salticide)
out=.cache/release
saltic="${SALTIC_HOME:-../saltic}"

part='(0|[1-9][0-9]{0,2})'
[[ "$number" =~ ^$part\.$part\.$part$ ]] || { echo "номер выпуска — мажор.минор.патч, части меньше 1000: $number" >&2; exit 1; }
# Вес версии — тот же, что seniority.weighed: новее версия — больше число
serial=$((BASH_REMATCH[1] * 1000000 + BASH_REMATCH[2] * 1000 + BASH_REMATCH[3]))

rm -rf "$out"
mkdir -p "$out" .cache/build/tools
key="$(mktemp)"
trap 'rm -f "$key"' EXIT
printf '%s\n' "${RELEASE_KEY:?нет секрета RELEASE_KEY}" > "$key"
public="$(openssl pkey -in "$key" -pubout -outform DER | tail -c 32 | od -An -v -tx1 | tr -d ' \n')"
grep -q "^KEY = \"$public\"$" soft/development/tarantul/offer.saltic \
    || { echo "RELEASE_KEY — не пара ключу KEY в offer.saltic" >&2; exit 1; }

"$saltic/bootstrap/saltic" tools/pack.saltic .cache/build/tools/pack 268435456 x86_64
rows=()
for app in "${apps[@]}"; do
    .cache/build/tools/pack "$app" "$number"
    title="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["title"])' ".cache/pack/$app/app.json")"
    file="$title-x86_64-linux.tar.gz"
    tar -czf "$out/$file" --owner=0 --group=0 -C .cache/pack --transform "s,^$app,$title," "$app"
    sum="$(sha256sum "$out/$file" | cut -d' ' -f1)"
    rows+=("\"$app\": {\"version\": \"$number\", \"file\": \"$file\", \"sha256\": \"$sum\"}")
done
printf '{"serial": "%s", "apps": {%s}}\n' "$serial" "$(IFS=,; echo "${rows[*]}")" > "$out/apps.json"
openssl pkeyutl -sign -rawin -inkey "$key" -in "$out/apps.json" | od -An -v -tx1 | tr -d ' \n' > "$out/apps.json.sig"
ls -l "$out"
