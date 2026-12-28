# Contributing to image

Thanks for helping! image reads, changes and writes pictures (PNG, JPEG, GIF, WebP) for BinX programs.

## Reporting a problem or an idea

Questions and open-ended ideas go to the [discussions board](https://github.com/orgs/binx-lang/discussions), shared by every BinX repository. For a bug or a concrete change, use the issue forms: they ask for what's needed to act on it (the smallest example, `binx --version`, your system). A picture that isn't read, or is read with wrong pixels, is the most useful thing to attach, if you may share it. Search the issues first; it may already be there. A security problem (a file that crashes the program, hangs it or makes it take too much memory) goes to GitHub's private [Report a vulnerability](https://github.com/binx-packages/image/security/advisories/new) form, never a public issue.

## Pull requests

Every change comes with a test, and `./test.sh` passes: it runs the tests and requires every line of the package to run. What reading a file must give comes from another program, never from this package: `tests/data/make.sh` makes the test pictures and writes down the pixels djpeg, dwebp and ImageMagick give. Format with `binx fmt`, and say what changed in the README. A change that should be faster comes with `binx bench` before and after (`bench/make.sh` makes the pictures).

For anything bigger than a fix, open an issue first. One pull request per change.

Everything else (how to behave, what makes a good change) is in the [BinX contributing guide](https://github.com/binx-lang/compiler/blob/main/CONTRIBUTING.md).

## License of contributions

This repository is licensed under the [Apache License, Version 2.0](LICENSE). By sending a pull request, you agree that your contribution is licensed the same way (section 5 of the license), including its patent grant. Only send code you wrote yourself, or code whose license allows it.
