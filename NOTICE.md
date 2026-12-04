# Notice

This repository is a packaging of two open-source projects by Laravel Holdings Inc.
Both are licensed under the MIT License, and both are used unmodified except for
the changes listed under "What we changed" in the README.

| Project | Repository | Version used | License |
|---|---|---|---|
| Laravel for Go application skeleton | https://github.com/laravel/go | Commit `6dd8bd22b9d335e55b190aa16f3271e73c97cd25` (branch `0.x`, 2026-12-04) | MIT |
| Laravel for Go framework | https://github.com/laravel/go-framework | Tag `v0.2.0` (Go module `go.laravel.com`, published 2026-12-04) | MIT |

The framework is compiled into the application by the `go.laravel.com v0.2.0`
requirement in `go.mod`, together with its own dependencies, which carry their
own licenses.

## License

Copyright (c) Laravel Holdings Inc.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in
all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.

## Base images

The Dockerfile builds on these images, pinned by digest:

- `node:22-alpine3.24` (Node.js is MIT licensed; the Alpine Linux base is MIT licensed)
- `golang:1.27.4-alpine3.24` (Go is BSD licensed; the Alpine Linux base is MIT licensed)
- `alpine:3.24.4` (MIT licensed)

This packaging, the `entrypoint.sh`, the Dockerfile, and the documentation are
released under the MIT License as well.
