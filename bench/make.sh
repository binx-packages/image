#!/bin/sh
# Makes the pictures the benchmarks read, in bench/data: a 2000 x 1500
# photo-like picture in every format. Needs cjpeg, cwebp and magick.
set -eu
cd "$(dirname "$0")"
mkdir -p data
cd data

magick -seed 3 -size 2000x1500 plasma:skyblue-darkgreen -blur 0x1 -attenuate 0.05 +noise Gaussian -depth 8 photo.ppm
magick photo.ppm photo.png
cjpeg -quality 85 -sample 2x2 photo.ppm > photo.jpg
cjpeg -quality 85 -progressive photo.ppm > progressive.jpg
magick photo.ppm +dither -colors 200 photo.gif
cwebp -quiet -q 80 photo.png -o lossy.webp
cwebp -quiet -lossless -m 3 photo.png -o lossless.webp
rm photo.ppm
ls -l
