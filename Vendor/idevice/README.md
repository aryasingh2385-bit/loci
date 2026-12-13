# idevice (not committed)

Loki's whole-iPhone mode links the MIT-licensed [idevice](https://github.com/jkcoxson/idevice)
FFI library. The binaries are large, so they are not stored in git. They are produced by the
GitHub Actions workflow and published on the repository's `latest` release.

Expected layout (created by `scripts/fetch-idevice.sh` or `scripts/build-idevice.sh`):

```
Vendor/idevice/
├── include/idevice.h
├── include/module.modulemap
├── ios/libidevice_ffi.a        (iPhone, arm64)
└── sim/libidevice_ffi.a        (iOS Simulator, arm64)
```

Without these files Loki still builds and runs; whole-iPhone mode then reports that it isn't
included in the build (`#if canImport(idevice)`).
