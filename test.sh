#!/bin/sh
# Runs the package's tests with coverage: ./test.sh [binx test arguments]
#
# Every line must run (100%). libwebp's test pictures are downloaded first
# (tests/data/fetch-webp-vectors.sh, 20 MB); without a network, their test
# says it was skipped.
set -eu
cd "$(dirname "$0")"

tests/data/fetch-webp-vectors.sh || echo "libwebp's pictures couldn't be downloaded: their test is skipped"
binx test --timeout 120 --coverage --min 100 "$@"
