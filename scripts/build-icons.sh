#!/usr/bin/env bash
#
# build-icons.sh — Tech Stack ikonlarını üretir ve README'deki bloğu yazar
#
# Purpose: Profil README'sinde her araç ayrı bir ikon olsun, fare üstüne gelince
#          adı görünsün (title) ve kendi sitesine gitsin. skillicons.dev tek
#          resim ürettiği için ikon başına ipucu veremiyor; bu yüzden ikonlar
#          bir kez indirilir, aynı koyu kutuya oturtulur ve repoda tutulur.
# Input:   scripts/icons.tsv (manifest) · ağ (skillicons.dev, cdn.simpleicons.org,
#          araçların kendi siteleri)
# Output:  assets/icons/<ad>.svg · README.md içinde tech-stack bloğu
# Exit:    0 tamam · 1 kullanım/ortam/indirme hatası
#
# Idempotent: aynı manifest ve aynı kaynaklar aynı dosyaları üretir.
# Commit atmaz; değişikliği git diff ile incele, sonra commit et.
#
# Uyum: bash 3.2 (stock macOS). Bağımlılık: curl, base64, file, awk.

set -euo pipefail

readonly ROOT="$(cd "$(dirname "$0")/.." && pwd)"
readonly MANIFEST="$ROOT/scripts/icons.tsv"
readonly ICON_DIR="$ROOT/assets/icons"
readonly README="$ROOT/README.md"
readonly MARK_START="<!-- tech-stack:start -->"
readonly MARK_END="<!-- tech-stack:end -->"

# skillicons.dev'in koyu kutusuyla aynı ölçü ve renk: karışık kaynaklar tek tip görünsün.
readonly TILE_BG="#242938"
readonly TILE_RADIUS=60
readonly LOGO_SIZE=150      # 256'lık kutuda logonun kapladığı alan
readonly ICON_PX=44         # README'deki görünen boyut

die() { printf 'build-icons: %s\n' "$1" >&2; exit 1; }

case "${1:-}" in
  -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
  "") ;;
  *) die "bilinmeyen seçenek: $1" ;;
esac

for tool in curl base64 file awk; do
  command -v "$tool" >/dev/null 2>&1 || die "$tool gerekli"
done
[ -f "$MANIFEST" ] || die "manifest yok: $MANIFEST"
grep -q "$MARK_START" "$README" || die "README'de $MARK_START işareti yok"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fetch() {  # $1 = url, $2 = hedef dosya
  curl -fsSL --max-time 30 -o "$2" "$1" || die "indirilemedi: $1"
}

xml_escape() {
  printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g'
}

tile_open() {  # $1 = ipucu
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">'
  printf '<title>%s</title>' "$(xml_escape "$1")"
  printf '<rect width="256" height="256" rx="%s" fill="%s"/>' "$TILE_RADIUS" "$TILE_BG"
}

build_skill() {  # $1 = skillicons id, $2 = çıktı
  fetch "https://skillicons.dev/icons?i=$1" "$2"
  # Geçersiz id 200 ile boş kutu döner; gerçek ikon en az bir <path> taşır.
  grep -q '<path' "$2" || die "skillicons'ta yok: $1"
}

build_simple() {  # $1 = slug, $2 = renk (hex), $3 = ipucu, $4 = çıktı
  local raw="$TMP/simple.svg" offset scale paths
  fetch "https://cdn.simpleicons.org/$1/$2" "$raw"
  paths="$(grep -o '<path[^>]*>' "$raw")" || die "simple-icons yanıtında path yok: $1"
  offset=$(( (256 - LOGO_SIZE) / 2 ))
  # simple-icons viewBox 24. LC_ALL=C: Türkçe yerelde awk ondalığı virgülle yazar, scale(6,25) iki eksene bölünür.
  scale="$(LC_ALL=C awk -v s="$LOGO_SIZE" 'BEGIN { printf "%.4f", s / 24 }')"
  {
    tile_open "$3"
    printf '<g transform="translate(%s %s) scale(%s)" fill="#%s">%s</g></svg>\n' \
      "$offset" "$offset" "$scale" "$2" "$paths"
  } > "$4"
}

build_image() {  # $1 = url, $2 = pad|full, $3 = ipucu, $4 = çıktı
  local raw="$TMP/image" mime data x size
  fetch "$1" "$raw"
  mime="$(file --mime-type -b "$raw")"
  case "$mime" in
    image/png|image/svg+xml|image/jpeg|image/webp) ;;
    *) die "beklenmeyen içerik ($mime): $1" ;;
  esac
  # Logo veri URI'si olarak gömülür: <img> içindeki SVG dışarıdan kaynak yükleyemez.
  data="$(base64 < "$raw" | tr -d '\n')"
  if [ "$2" = full ]; then x=0; size=256; else x=$(( (256 - LOGO_SIZE) / 2 )); size=$LOGO_SIZE; fi
  {
    tile_open "$3"
    printf '<image x="%s" y="%s" width="%s" height="%s" href="data:%s;base64,%s"/></svg>\n' \
      "$x" "$x" "$size" "$size" "$mime" "$data"
  } > "$4"
}

build_text() {  # $1 = "satır|satır", $2 = ipucu, $3 = çıktı
  local first second
  first="${1%%|*}"; second=""
  [ "$first" != "$1" ] && second="${1#*|}"
  {
    tile_open "$2"
    printf '<g fill="#ffffff" font-family="-apple-system,BlinkMacSystemFont,Segoe UI,Helvetica,Arial,sans-serif" font-weight="700" text-anchor="middle">'
    if [ -n "$second" ]; then
      printf '<text x="128" y="118" font-size="58">%s</text>' "$(xml_escape "$first")"
      printf '<text x="128" y="186" font-size="58" fill="#8fd4ff">%s</text>' "$(xml_escape "$second")"
    else
      printf '<text x="128" y="148" font-size="64">%s</text>' "$(xml_escape "$first")"
    fi
    printf '</g></svg>\n'
  } > "$3"
}

build_icon() {  # $1 = ad, $2 = ipucu, $3 = kaynak
  local out="$TMP/icons/$1.svg" kind="${3%%:*}" rest="${3#*:}"
  case "$kind" in
    skill)      build_skill "$rest" "$out" ;;
    simple)     build_simple "${rest%%:*}" "${rest#*:}" "$2" "$out" ;;
    image)      build_image "$rest" pad "$2" "$out" ;;
    image-full) build_image "$rest" full "$2" "$out" ;;
    text)       build_text "$rest" "$2" "$out" ;;
    *) die "bilinmeyen kaynak türü '$kind' ($1)" ;;
  esac
}

icon_tag() {  # $1 = ad, $2 = ipucu, $3 = link
  local label; label="$(xml_escape "$2")"
  printf '<a href="%s" title="%s"><img src="assets/icons/%s.svg" width="%s" height="%s" alt="%s" title="%s" /></a>\n' \
    "$3" "$label" "$1" "$ICON_PX" "$ICON_PX" "$label" "$label"
}

mkdir -p "$TMP/icons"
block="$TMP/block.md"
: > "$block"
section=""
count=0
while IFS=$'\t' read -r sec name label link source; do
  case "$sec" in ''|'#'*) continue ;; esac
  [ -n "$source" ] || die "eksik sütun: $sec / $name"
  if [ "$sec" != "$section" ]; then
    [ -n "$section" ] && printf '</p>\n\n' >> "$block"
    printf '**%s**\n\n<p>\n' "$sec" >> "$block"
    section="$sec"
  fi
  build_icon "$name" "$label" "$source"
  icon_tag "$name" "$label" "$link" >> "$block"
  count=$((count + 1))
  printf '  %-14s %s\n' "$name" "$label"
done < "$MANIFEST"
[ "$count" -gt 0 ] || die "manifest boş"
printf '</p>\n' >> "$block"

# Manifestten çıkan araçların eski ikonu kalmasın: dizin manifestle birebir.
rm -rf "$ICON_DIR"
mkdir -p "$ICON_DIR"
cp "$TMP/icons/"*.svg "$ICON_DIR/"

awk -v bf="$block" -v ms="$MARK_START" -v me="$MARK_END" '
  function emit(  l) { while ((getline l < bf) > 0) print l; close(bf) }
  index($0, ms) && !inb { inb = 1; print; print ""; emit(); print ""; next }
  index($0, me) &&  inb { inb = 0; print; next }
  inb { next }
  { print }
' "$README" > "$TMP/README.md"
cp "$TMP/README.md" "$README"

printf 'yazıldı: %s ikon (assets/icons/) + README tech-stack bloğu\n' "$count"
