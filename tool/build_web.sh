#!/usr/bin/env bash
# بناء نسخة الويب للنشر على gh-pages — المسار الفرعي إجباري.
#
# العيب اللي الملف ده بيقفله: بناء من غير --base-href بيطلع index.html فيه
# <base href="/"> ، والموقع منشور على /qaree-kutub/ ، فكل الأصول بترجع 404
# والصفحة تفضل على سبلاش «بيتم التحميل…» للأبد. السكربت ده بيبني بالمسار
# الصح وبيفشل لو الـbase href طلع غلط، قبل أي نشر.
set -euo pipefail
BASE="/qaree-kutub/"
cd "$(dirname "$0")/.."
flutter build web --release --web-renderer html --base-href "$BASE"
if ! grep -q "<base href=\"$BASE\"" build/web/index.html; then
  echo "خطأ: build/web/index.html مالوش base href = $BASE — متستخدمش البناء ده في النشر" >&2
  exit 1
fi
echo "البناء جاهز: build/web (base href = $BASE)"
