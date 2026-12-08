# Changelog

## 0.3.2
- Deep native & JS artifact-guided performance tuning (**~1.45× faster on native**, **~1.49× faster on JS** across mixed workload):
  - `Colors`: 256-entry `srgb_u8_to_linear_lut` eliminating `libm pow(x, 2.4)` on 8-bit `Color::lerp_oklab`, `Color::relative_luminance`, and `RGBColor::to_linear_rgb`; zero-allocation `StringView` `#hex` parsing (`parse_hex_view`) and fast `(` guard before relative-color scan; direct bit-packed `Color::lerp` without `round()`/`clamp()`.
  - `ColorsBlend`: hoisted `cos(h)`/`sin(h)` out of `to_gamut` binary search (eliminating 48 trig calls/op); replaced all 5 `pow()` calls in `delta_e_2000` with `POW_25_7` constant and inline `pow7`/square multiplications.
  - `ColorsDesign`: hoisted `default_viewing_conditions` to a static module constant (zero per-call alloc/math) and precomputed hue trig + `inv_alpha_scale` outside `Hct::to_rgba` nested binary search (~1,400 trig/pow calls eliminated per solve).
  - `ColorsTerm`: replaced 6-step loop + bounds-checked array indexing in `to_xterm256` with a direct 5-comparison threshold ladder.

## 0.3.1
- Performance: eliminated heap `Array[Array[Double]]` matrix allocations in `Colors/spaces.mbt` and reduced `Color::to_hex` / `rgba_u32_to_hex` from 7 string allocations to 1 `StringBuilder(size_hint=7/9)`.
- Infrastructure: aligned `BUILD.md`, `CHANGELOG.md`, and `scripts/api-snapshot.sh` with the `opraying/mbt-*` ecosystem standard.

## 0.3.0
- Added CSS Color 5 Relative Color Syntax (`from <color>` with `calc(...)` evaluator) and `parse_light_dark`.
- Upgraded `WideColor::parse` to preserve wide-gamut coordinates for `oklch`/`oklab`/`lab`/`lch`/`color-mix`.
- Upgraded `color-mix()` to support all 7 interpolation spaces and all 4 hue policies.
- Added Material 3 CAM16 + HCT solver (`ViewingConditions`, `Cam16`, `Hct`, `TonalPalette`).
- Added `ToJson`/`FromJson` for `Color`, `Rgba`, `WideColor`, `DynamicColor`, `NaN`/`Infinity` clamping hardening, and comprehensive golden vector & `native`/`js` snapshot tests (57 tests).

## 0.2.0
- Added `WideColor` / `ColorSpace` (Display P3, Extended sRGB, Rec.2020, A98, ProPhoto, XYZ-D65/D50 + Bradford), `Hwb`, `Cmyk`, `Lab`, `Lch`.
- Added `ColorsBlend` (OKLCH gamut mapping, multi-space `mix`/`Gradient`, Porter-Duff + 16 CSS blend modes, Delta E OK/76/2000, perceptual adjustments).
- Added `ColorsDesign` (WCAG 2.1, APCA-W3, `ensure_contrast`, CVD simulation, OKLCH 50–950 scale, harmonies, `DynamicColor`).
- Added `ColorsTerm` (TrueColor, xterm-256, ANSI-16).

## 0.1.0
- Initial release unifying `moonbit-community/colors` (MIT) and `holt/core/color`.
