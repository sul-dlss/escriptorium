#!/bin/sh
# Prepare one object (a druid folder of per-page ABBYY ALTO plus a
# whole-object PDF) for import into eScriptorium.
#
#   scripts/prepare-object.sh ~/Documents/data/vt/bc376yq3930 [data]
#
# Writes to <out>/<druid>/:
#   jp2/       page scans pulled losslessly out of the PDF (masters)
#   images/    <druid>_NNNN.jpg, for uploading to eScriptorium
#   alto.zip   the ALTO pages, with sourceImageInformation/fileName
#              rewritten to point at images/<druid>_NNNN.jpg
#
# eScriptorium matches each ALTO file to an uploaded image by that
# fileName, and ABBYY wrote the original .tif names, so they must change.
# Needs poppler (pdfimages) and macOS sips.
set -eu
src=${1%/}
druid=$(basename "$src")
out=${2:-data}/$druid
pdf=$src/$druid.pdf
[ -f "$pdf" ] || { echo "No $pdf (object has no whole-object PDF)"; exit 1; }

mkdir -p "$out/jp2" "$out/images" "$out/alto"
n_img=$(pdfimages -list "$pdf" | tail -n +3 | wc -l | tr -d ' ')
n_alto=$(ls "$src"/"${druid}"_[0-9]*.xml | wc -l | tr -d ' ')
[ "$n_img" = "$n_alto" ] || { echo "PDF has $n_img images but there are $n_alto ALTO pages; check by hand"; exit 1; }

pdfimages -jp2 "$pdf" "$out/jp2/p"
i=1
for f in "$out"/jp2/p-*; do
  name=$(printf '%s_%04d' "$druid" "$i")
  sips -s format jpeg -s formatOptions 95 "$f" --out "$out/images/$name.jpg" >/dev/null
  i=$((i + 1))
done

for x in "$src"/"${druid}"_[0-9]*.xml; do
  base=$(basename "$x" .xml)
  # ABBYY writes Polygon POINTS as "x,y x,y"; eScriptorium's ALTO parser
  # only reads "x y x y" and drops blocks it can't parse (with their lines).
  sed "s#<fileName>[^<]*</fileName>#<fileName>$base.jpg</fileName>#" "$x" |
    perl -pe 's/POINTS="([^"]*)"/($p = $1) =~ tr{,}{ }; qq{POINTS="$p"}/ge' |
    # ABBYY lines have no ID, so a second import (e.g. as a separate
    # ground-truth transcription) would duplicate every line instead of
    # matching it. Give each line a stable ID.
    perl -pe 's/<TextLine(?![^>]*\sID=)/"<TextLine ID=\"line_" . ++$n . "\""/ge' > "$out/alto/$base.xml"
done
rm -f "$out/alto.zip"
(cd "$out/alto" && zip -q ../alto.zip ./*.xml)
echo "$druid: $n_img pages -> $out"
