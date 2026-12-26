# Web sürümünü derler: bash .github/web.sh <çıktı klasörü> [ek flutter seçenekleri]
set -euo pipefail
C=$1; shift
cd "$(dirname "$0")/../app"
flutter build web --release --base-href /bebegim-ve-biz/ --no-web-resources-cdn --no-wasm-dry-run --build-name "$SURUM" --build-number "${SURUM##*.}" "$@"
sed -i "s/__SURUM__/$SURUM/; s/__FLUTTER__/$FLUTTER/" build/web/sw.js
! grep -n '__' build/web/sw.js
# Tarayıcı kullanmadığı hata ayıklama dosyaları yayımlanmaz.
find build/web -name '*.symbols' -delete
touch build/web/.nojekyll
rm -rf "$C"; mkdir -p "$(dirname "$C")"; cp -r build/web "$C"
du -sh "$C"; ls -la "$C"
