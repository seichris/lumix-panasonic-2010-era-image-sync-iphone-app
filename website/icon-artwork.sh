#!/bin/bash
# Regenerate the static gallery from the same cases, titles and PNGs as the iPhone picker.
set -euo pipefail
cd "$(dirname "$0")"
src=../LumixProbe
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
{
  echo 'import Foundation'
  sed -n '/^enum AppIconChoice:/,/^    static func icons(forCamera/{ /static func icons(forCamera/!p; }' "$src/AppIconSelection.swift"
  cat <<'SWIFT'
}
for icon in AppIconChoice.allCases {
    guard let family = icon.cameraModels else { continue }
    let model = family.components(separatedBy: " / ")[0].split(separator: "-").last!
    print(model, icon.rawValue, icon.title, separator: "\t")
}
SWIFT
} > "$scratch/export.swift"
swift "$scratch/export.swift" > "$scratch/icons.tsv"
mkdir -p public/icons
while IFS=$'\t' read -r model icon label; do
  cwebp -quiet -q 88 -resize 240 240 "$src/Assets.xcassets/$icon"IconPreview.imageset/*.png -o "public/icons/$icon.webp"
done < "$scratch/icons.tsv"
cp "$scratch/icons.tsv" icons.tsv
