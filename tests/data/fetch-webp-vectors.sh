#!/bin/sh
# Downloads libwebp's own test pictures (20 MB, one fixed commit) into
# testdata/webp-vectors for conformance_test.bx, which checks each one's
# pixels against webp-vectors.txt (what `dwebp -nodither` gives).
set -eu
cd "$(dirname "$0")"

[ -d webp-vectors ] && exit 0
commit=06ddd96e276c2c638a72d39d3c0f340afd61978c
rm -rf webp-vectors.part
mkdir webp-vectors.part
trap 'rm -rf webp-vectors.part webp-vectors.tar.gz' EXIT

curl -sSfL -m 300 -o webp-vectors.tar.gz "https://github.com/webmproject/libwebp-test-data/archive/$commit.tar.gz"
tar xzf webp-vectors.tar.gz -C webp-vectors.part --strip-components 1
mv webp-vectors.part webp-vectors
