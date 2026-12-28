# image

Pictures for [BinX](https://github.com/binx-lang/compiler), written in BinX: reads PNG, JPEG, GIF and WebP; resizes, crops and turns them; writes PNG and JPEG.

```sh
binx add github.com/binx-packages/image
```

```
import fs
import image

fn main() -> ! {
  let photo = image.decode(fs.read_bytes("photo.webp"))

  let small = photo.fit(800, 600)
  fs.write_bytes("small.jpg", image.encode_jpeg(small, 85))
}
```

What it does, in short:

- **The formats people upload.** PNG: every colour type, bit depth (1 to 16), interlacing and transparency, checksums verified. JPEG: baseline, extended and progressive, every sampling, grey, RGB and CMYK, restart markers, and photos turned the way the camera was held (EXIF). GIF: single pictures and animations, with transparency, interlacing and every way a frame leaves the screen. WebP: lossy, lossless, opacity and animations.
- **The same pixels as the programs everybody uses.** Not "close": the same numbers as libjpeg-turbo, libwebp, ImageMagick and Go give (see [Testing](#testing)).
- **Hostile files can't hurt.** A damaged file gives an error, never a crash or an endless loop, and a tiny file that claims to be a huge picture is refused before it's unpacked.
- **Good small pictures.** Five filters, up to Lanczos, with colours that stay right beside transparent parts.
- **Every line of the package is run by its tests.**

## Contents

- [Reading](#reading)
- [Checking an upload](#checking-an-upload)
- [Changing](#changing)
- [Pixels](#pixels)
- [Writing](#writing)
- [Animations](#animations)
- [What it doesn't do](#what-it-doesnt-do)
- [Compared with Go](#compared-with-go)
- [Speed](#speed)
- [Security](#security)
- [Testing](#testing)

## Reading

| Function | What it does |
|---|---|
| `decode(data: Bytes) -> Image!` | The picture; an animation's first frame. |
| `decode_with(data, options) -> Image!` | The same, with your settings. |
| `decode_all(data) -> Animation!` | Every frame ([Animations](#animations)). |
| `info(data) -> Info!` | Format and size from the header, without unpacking. |
| `format(data) -> Format?` | `image.Png`, `image.Jpeg`, `image.Gif`, `image.Webp` or none, from the first bytes. |
| `too_large(e) -> Bool` | Whether an error comes from a limit ([Checking an upload](#checking-an-upload)). |

The format comes from the bytes, never from the file's name.

`Options` (all optional):

| Setting | Default | What it does |
|---|---|---|
| `max_bytes` | 52428800 (50 MB) | Refuses a bigger file. |
| `max_pixels` | 50000000 | Refuses a bigger picture, all frames of an animation counted together. |
| `max_frames` | 1000 | Refuses an animation with more frames. |
| `orient` | true | Turns a JPEG the way the camera was held. |
| `deep` | false | Keeps the 16 bits of a 16-bit PNG. |

A picture takes 8 bytes of memory per pixel, and reading one up to three times that: lower `max_pixels` when uploads come from strangers.

## Checking an upload

`info` reads only the header, so it's cheap to ask first:

```
let info = image.info(upload)
print("{info.format.text()} {info.width} x {info.height} {info.mime()}")   // webp 183 x 141 image/webp
```

`info.format` is one of `image.Png`, `image.Jpeg`, `image.Gif` and `image.Webp`, so a `match` on it covers them all. Each has a `text()` (`"png"`) and a `mime()` (`"image/png"`).

`too_large` says whether an error comes from a limit, to answer 413 rather than 400:

```
let o = image.Options(max_bytes: 200_000, max_pixels: 2000 * 2000)
let logo = image.decode_with(upload, o) catch e {
  // e.message: "image: 6000 x 4000 is too big: the limit is 4000000 pixels"
  let status = image.too_large(e) ? 413 : 400
  ...
}
```

Writing a picture again (`encode_png(decode(upload))`) leaves behind everything that isn't pixels: comments, GPS places, and anything hidden in the file.

## Changing

Each gives a new image; the first one stays as it was.

| Method | What it does |
|---|---|
| `fit(w, h)` | As big as fits in w x h, proportions kept. Never bigger than it was. |
| `fill(w, h)` | Exactly w x h, proportions kept: what sticks out is cut, the middle stays. |
| `fill_with(w, h, filter, x, y)` | The same, choosing what stays: `x` and `y` from 0 (left, top) to 100 (right, bottom). |
| `resize(w, h)` | Exactly w x h, stretched if need be. |
| `crop(x, y, w, h)` | That part. |
| `rotate_right()`, `rotate_left()`, `rotate_half()` | Turned. |
| `flip_horizontal()`, `flip_vertical()` | Mirrored. |
| `draw(top, x, y)` | With another image over it: a watermark, a logo. |
| `flatten(color)` | Without opacity, laid on a colour. |

`fit_with` and `resize_with` take a filter:

| Filter | Good for |
|---|---|
| `image.CatmullRom` | The default: sharp, for photos and logos. |
| `image.Lanczos` | A little sharper still, and slower. |
| `image.Bilinear` | Softer and faster. |
| `image.Box` | Averages: fast, for much smaller pictures. |
| `image.Nearest` | No mixing: pixel art. |

```
let avatar = photo.fill(64, 64)
let mark = image.filled(10, 10, image.Color(255, 0, 0, 128))
let done = avatar.draw(mark, 50, 50)
```

## Pixels

An `Image` has a `width`, a `height`, and `pixels`: one number each, `0xRRGGBBAA`, row by row. The colours aren't multiplied by the opacity.

```
let c = photo.at(10, 20)                       // Color: c.r, c.g, c.b, c.a from 0 to 255

var m = image.filled(300, 200, image.rgb(0, 30, 80))
m.pixels[20 * m.width + 10] = image.pixel(image.rgb(255, 255, 255))
```

`rgba()` gives the pixels as bytes and `from_rgba(w, h, bytes)` makes an image of them. A 16-bit PNG read with `deep: true` has `depth` 16 and pixels of `0xRRRRGGGGBBBBAAAA`; `to_8_bits()` makes it an ordinary one.

## Writing

| Function | What it does |
|---|---|
| `encode_png(m) -> Bytes!` | Exact. Picks the smallest kind of PNG that keeps every pixel: grey, a palette, or colours, with opacity only when there is some. |
| `encode_png_with(m, level)` | With the compression level, 0 (fast) to 9 (small); 6 is usual. |
| `encode_jpeg(m, quality) -> Bytes!` | Small. `quality` from 1 to 100; 85 is a good start. What can be seen through is laid on white. |
| `encode_jpeg_with(m, quality, full_color)` | Keeps the colours at full size (4:4:4): sharper red text, a bigger file. |

## Animations

```
let a = image.decode_all(fs.read_bytes("truck.gif"))
for f in a.frames {
  print("{f.delay} ms: {f.image.width} x {f.image.height}")
}
```

Each frame is the whole picture as it's seen at that moment, ready to use. `plays` is how many times to show it, 0 for ever. A still picture is an animation of one frame.

## What it doesn't do

- Write GIF, WebP or progressive JPEG, or animations.
- AVIF, HEIC, TIFF, BMP, SVG.
- JPEG with arithmetic coding, 12 bits, or lossless: refused with a message. Browsers don't read these either.
- Colour profiles and gamma: the numbers are given as they are in the file, like Go's package does. A photo in Display P3 looks a little pale when read as sRGB. CMYK is turned into RGB by the simple formula, without the printer's profile.
- Animated PNG: read as its still picture.
- A JPEG cut short is refused, not half shown.
- Reading piece by piece from a socket: the file is a `Bytes`.

## Compared with Go

| | BinX `image` | Go `image/*` and `golang.org/x/image` |
|---|---|---|
| PNG, JPEG, GIF | yes | yes |
| WebP lossy, lossless, opacity | yes | yes |
| WebP animations | yes | no |
| Limits on size, by default | yes | no: call `DecodeConfig` first |
| EXIF orientation | yes | no |
| Lossy pixels equal to libjpeg-turbo and libwebp | yes | no: simpler upsampling |
| Resizing | five filters | four, in `x/image/draw` |
| Smallest PNG kind chosen when writing | yes | no |
| Write GIF | no | yes |

## Speed

Milliseconds per call, lower is better: `binx bench` against Go 1.25 with `golang.org/x/image` 0.33 (`bench/go`), on an Apple M1, the best of four runs each. "Tuned" is the same code built with `--unchecked`. Reading is from a file of 2000 x 1500 pixels to RGBA pixels (`bench/make.sh` makes them); changing and writing start from a picture of 700 x 500, drawing it included.

| | BinX default | BinX tuned | Go |
|---|---|---|---|
| read PNG | 58 | 50 | 89 |
| read JPEG | 36 | 23 | 35 |
| read JPEG, progressive | 54 | 39 | 51 |
| read GIF | 21 | 15 | 34 |
| read WebP, lossy | 81 | 55 | 56 |
| read WebP, lossless | 76 | 73 | 118 |
| `info` of a JPEG | 0.03 | 0.03 | 0.04 |
| resize to 200 x 143, Catmull-Rom | 4.5 | 3.1 | 6.4 |
| resize to 200 x 143, bilinear | 3.4 | 2.3 | 4.1 |
| write PNG (a drawing) | 13 | 8.8 | 13 |
| write PNG (a photo, level 1) | 161 | 81 | 273 |
| write PNG (a photo, level 6) | 351 | 273 | 823 |
| write PNG (a photo, level 9) | 355 | 275 | 1002 |
| write JPEG | 8.2 | 6.1 | 6.9 |

The photo is 2000 x 1500 pixels. As PNG it takes 3.1 MB at every level here, and 4.0, 3.6 and 3.6 MB with Go. The C libraries, which use the processor's vector instructions, read a JPEG or a lossy WebP three to four times as fast as either.

A photo of 4000 x 3000 takes 123 MB at its peak to read as JPEG, 174 MB progressive, about 100 MB as lossy WebP and 251 MB as lossless.

## Security

- `max_bytes` and `max_pixels` are checked on the header, before any memory is taken for pixels.
- Every length in a file is checked against the file. The tests damage and cut every test picture thousands of times (with a PNG's checksums set right again, so that the damage gets through) and require an error or a whole picture.
- A progressive JPEG may have 100 scans at most, and the tables of a lossless WebP a fixed size: both are known ways to keep a reader busy with a tiny file.
- A lossless picture of one colour is honestly tiny, so a file of 100 bytes may hold 50 million pixels and need 400 MB: that is what `max_pixels` is for.

A problem of this kind goes to the [private form](https://github.com/binx-packages/image/security/advisories/new), not to a public issue.

## Testing

`./test.sh` runs everything and requires every line of the package to run. What a file must give always comes from another program:

| Pictures | Compared with | Result |
|---|---|---|
| [PngSuite](http://www.schaik.com/pngsuite/), 176 files | Go's `image/png` | 162 identical, the 14 corrupt ones refused by both |
| 28 JPEG files: seven samplings, baseline and progressive, restarts, scans, qualities 1 to 100, CMYK | libjpeg-turbo's `djpeg` (the CMYK one: the original) | identical |
| 21 WebP files and animations | `dwebp -nodither`, ImageMagick | identical |
| libwebp's own 131 test pictures (downloaded, 20 MB) | `dwebp -nodither` | identical |
| GIF animations and interlacing | ImageMagick | every frame identical |
| PNG written | read back, and by Go | identical |
| JPEG written | `cjpeg` at the same settings | the same pixels once read |

`tests/data/make.sh` makes the pictures and the expected numbers again.

## Licence

[Apache-2.0](LICENSE). [NOTICE](NOTICE) has the credits.
