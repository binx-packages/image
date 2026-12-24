// The same work as image_bench.bx, with Go's image packages and
// golang.org/x/image. Run bench/make.sh first, then
//
//	go test -bench . -count 5
package bench

import (
	"bytes"
	"image"
	"image/color"
	_ "image/gif"
	"image/jpeg"
	"image/png"
	"os"
	"testing"

	"golang.org/x/image/draw"
	_ "golang.org/x/image/webp"
)

func decode(b *testing.B, name string) {
	for b.Loop() {
		data, err := os.ReadFile("../data/" + name)
		if err != nil {
			b.Fatal(err)
		}
		m, _, err := image.Decode(bytes.NewReader(data))
		if err != nil {
			b.Fatal(err)
		}

		// The pixels as RGBA, as BinX gives them.
		out := image.NewRGBA(m.Bounds())
		draw.Draw(out, out.Bounds(), m, image.Point{}, draw.Src)
	}
}

func BenchmarkDecodePNG(b *testing.B)             { decode(b, "photo.png") }
func BenchmarkDecodeJPEG(b *testing.B)            { decode(b, "photo.jpg") }
func BenchmarkDecodeJPEGProgressive(b *testing.B) { decode(b, "progressive.jpg") }
func BenchmarkDecodeGIF(b *testing.B)             { decode(b, "photo.gif") }
func BenchmarkDecodeWebPLossy(b *testing.B)       { decode(b, "lossy.webp") }
func BenchmarkDecodeWebPLossless(b *testing.B)    { decode(b, "lossless.webp") }

func drawn() *image.RGBA {
	m := image.NewRGBA(image.Rect(0, 0, 700, 500))
	for y := range 500 {
		for x := range 700 {
			m.SetRGBA(x, y, color.RGBA{uint8(x / 3), uint8(y / 2), uint8(x * y >> 9), 255})
		}
	}
	return m
}

func BenchmarkInfoJPEG(b *testing.B) {
	for b.Loop() {
		data, _ := os.ReadFile("../data/photo.jpg")
		if _, _, err := image.DecodeConfig(bytes.NewReader(data)); err != nil {
			b.Fatal(err)
		}
	}
}

func BenchmarkDrawOnly(b *testing.B) {
	for b.Loop() {
		drawn()
	}
}

func resize(b *testing.B, k draw.Interpolator) {
	for b.Loop() {
		m := drawn()
		out := image.NewRGBA(image.Rect(0, 0, 200, 143))
		k.Scale(out, out.Bounds(), m, m.Bounds(), draw.Src, nil)
	}
}

func BenchmarkResizeCatmullRom(b *testing.B) { resize(b, draw.CatmullRom) }
func BenchmarkResizeBilinear(b *testing.B)   { resize(b, draw.BiLinear) }

func BenchmarkEncodePNG(b *testing.B) {
	for b.Loop() {
		var w bytes.Buffer
		if err := png.Encode(&w, drawn()); err != nil {
			b.Fatal(err)
		}
		b.ReportMetric(float64(w.Len()), "bytes")
	}
}

func BenchmarkEncodeJPEG(b *testing.B) {
	for b.Loop() {
		var w bytes.Buffer
		if err := jpeg.Encode(&w, drawn(), &jpeg.Options{Quality: 85}); err != nil {
			b.Fatal(err)
		}
		b.ReportMetric(float64(w.Len()), "bytes")
	}
}
