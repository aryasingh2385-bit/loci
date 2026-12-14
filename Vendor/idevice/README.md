# idevice (not committed)

Loci's whole-iPhone mode links the MIT-licensed [idevice](https://github.com/jkcoxson/idevice) FFI
library. The binaries are large, so git doesn't store them. The GitHub Actions workflow builds them
and attaches them to each release as `idevice-vendor.zip`.

`scripts/fetch-idevice.sh` or `scripts/build-idevice.sh` creates this layout:

```
Vendor/idevice/
├── include/idevice.h
├── include/module.modulemap
├── ios/libidevice_ffi.a        (iPhone, arm64)
└── sim/libidevice_ffi.a        (iOS Simulator, arm64)
```

Without these files Loci still builds and runs, and whole-iPhone mode reports that it isn't
included in the build (`#if canImport(idevice)`).

## Related
- [[ARCHITECTURE]] · [[Whole iPhone mode]]
- Up: [[Loci]]
