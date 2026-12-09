# opraying/colors

Zero-FFI pure-MoonBit color standard library (`native + wasm + js`) shared across the `opraying/*` ecosystem (`holt`, `ui`, `ui-native`, `fabric`, `tailwind`, and `motion`).

## Packages

| Package | Purpose |
| :--- | :--- |
| **`opraying/colors/Colors`** | Packed `0xRRGGBBAA` `Color`, normalized `[0,1]` `Rgba`, wide-gamut `WideColor` (`DisplayP3`, `ExtendedSrgb`, `LinearSrgb`, `A98Rgb`, `ProPhotoRgb`, `Rec2020`, `XyzD65`, `XyzD50` + Bradford), `RGBColor`/`LinearRGBColor`/`XYZColor`/`LUVColor` (adapted from `moonbit-community/colors`), `Hsv`/`Hsl`/`Hwb`/`Cmyk`/`Lab`/`Lch`/`Oklab`/`Oklch`, hue-preserving `ColorModel`, CSS Color 4 parser & formatter (`#hex`, `rgb`, `hsl`, `oklch`, `oklab`, `lab`, `lch`, `hwb`, `color(...)`, `color-mix(...)`, 148 named colors). |
| **`opraying/colors/ColorsBlend`** | CSS Color 4 OKLCH binary-search gamut mapping (`in_gamut`, `to_gamut`, `to_srgb_gamut`, `to_p3_gamut`), multi-space premultiplied `mix` & `Gradient` with 4 `HueInterpolation` policies, Porter-Duff compositing (`alpha_over`, `composite`), all 16 W3C CSS blend modes (`blend_mode`), Delta E (`delta_e_ok`, `delta_e_76`, `delta_e_2000`), and perceptual adjustments (`lighten`, `darken`, `saturate`, `desaturate`, `rotate_hue`, `tint`, `shade`, `tone`, `invert`, `grayscale`). |
| **`opraying/colors/ColorsDesign`** | WCAG 2.1 (`wcag_contrast`, `wcag_level`, `meets_wcag_aa`, `meets_wcag_aaa`), APCA-W3 (`contrast_apca`), contrast auto-remediation (`ensure_contrast`), Color Vision Deficiency simulation (`simulate_cvd`), OKLCH 50–950 & Tonal scales, color harmonies, and cross-platform `DynamicColor` (Light / Dark / High-Contrast). |
| **`opraying/colors/ColorsTerm`** | Terminal / TUI color quantization (24-bit TrueColor, xterm-256, ANSI-16) and SGR escape sequence formatting. |

## Build & Test

```bash
./scripts/ci.sh
```

## License

Apache-2.0 (see [LICENSE](LICENSE)). Color space types `RGBColor`, `LinearRGBColor`, `XYZColor`, `LUVColor` and conversion traits are adapted from `moonbit-community/colors` under the MIT License.

Commands and invariants are in [`AGENTS.md`](AGENTS.md). Release notes are in [`CHANGELOG.md`](CHANGELOG.md).
