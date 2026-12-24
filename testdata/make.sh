#!/bin/sh
# Makes the files in testdata/small and what reading them must give
# (expected.txt), with other programs: libjpeg-turbo (cjpeg, djpeg),
# libwebp (cwebp, dwebp, gif2webp), and ImageMagick (magick) for GIF.
# Only needed to add files: the results are kept in the repository.
#
#   brew install jpeg-turbo webp imagemagick
set -eu
trap 'rm -f expected.new' EXIT
cd "$(dirname "$0")"
rm -rf small tmp
mkdir small tmp

python3 make.py draw tmp
magick tmp/clear.pam tmp/clear.png
magick tmp/plain.ppm tmp/plain.png
magick tmp/tiny.ppm tmp/tiny.png

# ---- JPEG: samplings, qualities, progressive, restarts, colour spaces
for s in 1x1 2x1 1x2 2x2 4x1 1x4 4x2; do
  cjpeg -quality 80 -sample $s tmp/plain.ppm > small/$s.jpg
  cjpeg -quality 80 -progressive -sample $s tmp/plain.ppm > small/$s-progressive.jpg
done
cjpeg -sample 2x2,2x1,1x2 tmp/plain.ppm > small/mixed.jpg
cjpeg -sample 3x2,1x2,1x1 tmp/plain.ppm > small/thirds.jpg
cjpeg -quality 100 tmp/plain.ppm > small/q100.jpg
cjpeg -quality 1 tmp/plain.ppm > small/q1.jpg 2> tmp/log
cjpeg -quality 100 -optimize tmp/plain.ppm > small/optimized.jpg
cjpeg -restart 1B tmp/plain.ppm > small/restart.jpg
cjpeg -restart 1B -progressive tmp/plain.ppm > small/restart-progressive.jpg
cjpeg -grayscale tmp/plain.ppm > small/grey.jpg
cjpeg -grayscale -progressive tmp/plain.ppm > small/grey-progressive.jpg
cjpeg -rgb tmp/plain.ppm > small/rgb.jpg
cjpeg -quality 100 -progressive tmp/plain.ppm > small/fine-progressive.jpg
cjpeg -sample 2x2 tmp/tiny.ppm > small/tiny.jpg
printf '0;\n1;\n2;\n' > tmp/scans
cjpeg -scans tmp/scans tmp/plain.ppm > small/scans.jpg
for f in small/*.jpg; do
  djpeg -pnm "$f" > tmp/out.pnm
  python3 make.py hash "$f" tmp/out.pnm >> expected.new
done

# Four inks: checked against the picture they were made from.
magick tmp/plain.ppm -colorspace CMYK -sampling-factor 1x1 -quality 95 small/ycck.jpg

# ---- WebP: lossy, lossless, opacity
cwebp -quiet -q 60 tmp/plain.png -o small/lossy.webp
cwebp -quiet -q 0 -segments 4 -f 100 -sharpness 7 tmp/plain.png -o small/rough.webp
cwebp -quiet -q 40 -f 50 -nostrong tmp/plain.png -o small/simple.webp
cwebp -quiet -q 100 -m 6 tmp/plain.png -o small/fine.webp
cwebp -quiet -q 95 -f 0 tmp/tiny.png -o small/tiny.webp
for f in none fast best; do
  cwebp -quiet -q 50 -alpha_filter $f tmp/clear.png -o small/clear-$f.webp
done
cwebp -quiet -q 50 -alpha_method 0 tmp/clear.png -o small/clear-plain.webp
cwebp -quiet -lossless -exact tmp/clear.png -o small/lossless-clear.webp
cwebp -quiet -lossless -m 6 -q 100 tmp/plain.png -o small/lossless.webp
cwebp -quiet -lossless -m 0 -q 0 tmp/plain.png -o small/lossless-fast.webp
magick tmp/plain.ppm -resize 300% tmp/large.png
cwebp -quiet -lossless -m 6 -q 100 tmp/large.png -o small/lossless-large.webp
magick tmp/large.png -seed 7 -attenuate 0.3 +noise Gaussian tmp/grainy.png
cwebp -quiet -lossless -m 3 tmp/grainy.png -o small/lossless-grainy.webp
for n in 2 4 16 200; do
  magick tmp/plain.ppm +dither -colors $n tmp/few.png
  cwebp -quiet -lossless tmp/few.png -o small/colors-$n.webp
done
for f in small/*.webp; do
  dwebp -quiet -nodither -pam "$f" -o tmp/out.pam
  python3 make.py hash "$f" tmp/out.pam >> expected.new
done

# ---- animations: each way a frame can leave the picture
magick -size 40x30 xc:none -fill red -draw 'circle 15,15 15,3' tmp/red.png
magick -size 40x30 xc:none -fill blue -draw 'circle 20,15 20,5' tmp/blue.png
for d in None Background Previous; do
  magick -delay 10 -loop 3 \( tmp/plain.png -colors 32 -dispose None \) \
    \( tmp/red.png -page +10+8 -dispose $d \) \( tmp/blue.png -page +15+12 -dispose $d \) \
    \( tmp/red.png -page +12+15 -dispose $d \) small/$d.gif
  magick small/$d.gif -coalesce tmp/$d-%d.pam
  for i in 0 1 2 3; do
    python3 make.py hash "small/$d.gif#$i" tmp/$d-$i.pam >> expected.new
  done

  # The same animation as WebP must show the same frames.
  gif2webp -quiet small/$d.gif -o small/$d.webp
  for i in 0 1 2 3; do
    python3 make.py hash "small/$d.webp#$i" tmp/$d-$i.pam >> expected.new
  done
done
magick tmp/plain.ppm -colors 60 -interlace GIF small/interlaced.gif
magick small/interlaced.gif tmp/out.pam
python3 make.py hash small/interlaced.gif tmp/out.pam >> expected.new

mv expected.new expected.txt
rm -rf tmp
