#!/bin/bash
# Run from website/ with cwebp installed, only when the app artwork changes.
set -eu
dest=public/images
src=../LumixProbe/Assets.xcassets
mkdir -p "$dest"
while read -r model; do
  icon=$model
  case "$model" in
    GM1S) icon=GM1SBlue ;;
    GM1) icon=GM1Orange ;;
    GM5) icon=GM5Red ;;
    GX80) icon=GX85Silver ;;
    G80) icon=G85 ;;
    SZ8) icon=SZ8Pink ;;
    FT5) icon=FT5Blue ;;
    GF7) icon=GF7Brown ;;
    TZ99) icon=TZ99White ;;
    G7) icon=G7Silver ;;
    GF6) icon=GF6Red ;;
    GF8) icon=GF8Orange ;;
    GX9) icon=GX9Silver ;;
  esac
  cwebp -quiet -q 83 -resize 600 600 "$src/$icon.appiconset/"*.png -o "$dest/$model.webp"
done < <(sed -nE 's/^\| Panasonic (DC|DMC)-([A-Z0-9]+) .*/\2/p' ../COMPATIBILITY.md)
for file in ../AppStore/Screenshots/iphone/en-US/iphone-6.9/*.png; do
  name=$(basename "$file")
  cwebp -quiet -q 83 -resize 660 0 "$file" -o "$dest/screen-${name:0:2}.webp"
done
