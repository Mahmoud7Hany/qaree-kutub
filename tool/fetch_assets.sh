#!/usr/bin/env bash
# جلب الأصول المولّدة لمشروع «قارئ كتب».
# الخطوط (TTF) وملفات PNG للأيقونة ملفات ثنائية لا تُدفع للريبو
# (دفع GitHub النصي يرفضها)، فهذا السكربت يعيد توليدها من مصادر نصية
# ملتزمة في الريبو: الـ SVG للأيقونة + روابط Google Fonts المثبتة.
# الاستخدام (من جذر المشروع):
#   bash tool/fetch_assets.sh
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== تنزيل الخطوط (Noto Kufi Arabic + Noto Naskh Arabic) =="
mkdir -p assets/fonts
dl() { # dl <url> <dest>
  if [ -s "$2" ]; then echo "موجود: $2 — تخطي"; return; fi
  echo "تنزيل $2"
  curl -fsSL "$1" -o "$2"
  file "$2" | grep -qi "TrueType" || { echo "خطأ: $2 ليس ملف TTF صالح"; exit 1; }
}
dl "https://fonts.gstatic.com/s/notokufiarabic/v27/CSRp4ydQnPyaDxEXLFF6LZVLKrodhu8t57o1kDc5Wh5v34bP.ttf" \
   "assets/fonts/NotoKufiArabic-Regular.ttf"
dl "https://fonts.gstatic.com/s/notokufiarabic/v27/CSRp4ydQnPyaDxEXLFF6LZVLKrodhu8t57o1kDc5Wh6I2IbP.ttf" \
   "assets/fonts/NotoKufiArabic-Bold.ttf"
dl "https://fonts.gstatic.com/s/notonaskharabic/v44/RrQ5bpV-9Dd1b1OAGA6M9PkyDuVBePeKNaxcsss0Y7bwvc5krA.ttf" \
   "assets/fonts/NotoNaskhArabic-Regular.ttf"
dl "https://fonts.gstatic.com/s/notonaskharabic/v44/RrQ5bpV-9Dd1b1OAGA6M9PkyDuVBePeKNaxcsss0Y7bwWslkrA.ttf" \
   "assets/fonts/NotoNaskhArabic-Bold.ttf"

echo "== توليد PNG الأيقونة من SVG =="
mkdir -p assets/icon
svg_to_png() { # svg_to_png <svg> <png> <size>
  if [ -s "$2" ]; then echo "موجود: $2 — تخطي"; return; fi
  if command -v rsvg-convert >/dev/null 2>&1; then
    rsvg-convert -w "$3" -h "$3" "$1" -o "$2"
  elif python3 -c "import cairosvg" 2>/dev/null; then
    python3 -c "import cairosvg,sys; cairosvg.svg2png(url=sys.argv[1], write_to=sys.argv[2], output_width=int(sys.argv[3]), output_height=int(sys.argv[3]))" "$1" "$2" "$3"
  elif command -v inkscape >/dev/null 2>&1; then
    inkscape "$1" --export-type=png --export-filename="$2" -w "$3" -h "$3"
  else
    echo "خطأ: لا يوجد محول SVG→PNG (ثبّت rsvg-convert أو cairosvg أو inkscape)"
    echo "الملفات الموجودة تكفي للبناء إن كانت PNGs مولّدة مسبقاً."
    exit 1
  fi
  echo "ولّدت $2"
}
svg_to_png "assets/icon/icon.svg"           "assets/icon/icon.png"            1024
svg_to_png "assets/icon/icon-foreground.svg" "assets/icon/icon-foreground.png" 1024
svg_to_png "assets/icon/icon.svg"           "assets/icon/icon-512.png"        512
svg_to_png "assets/icon/icon.svg"           "assets/icon/icon-192.png"        192

echo "== تم: كل الأصول جاهزة =="
ls -la assets/fonts assets/icon
