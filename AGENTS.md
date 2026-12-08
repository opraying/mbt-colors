# AGENTS.md — `opraying/colors`

Ring-0 pure-MoonBit color library (`native + wasm + js`). Zero FFI, zero external dependencies.

## Layout

- `Colors/spaces.mbt`: `RGBColor`, `LinearRGBColor`, `XYZColor`, `LUVColor`, `ToRGB`/`ToLinearRGB`/`ToXYZ`/`ToLUV`/`Blend` traits, sRGB gamma transfer functions, D65 XYZ/LUV matrices.
- `Colors/packed.mbt`: Packed `0xRRGGBBAA` `Color`, `UInt32` helpers, `lerp`/`lerp_oklab`, WCAG `relative_luminance`/`contrast_ratio`.
- `Colors/rgba.mbt`: Straight normalized `[0.0, 1.0]` `Rgba`, `Hsv`, `Hsl`, `Oklab`, `Oklch`, conversions, and hue-preserving `ColorModel`.
- `Colors/css.mbt`: CSS Color 4 parser (`parse_css_color`, `Color::parse`, `Rgba::parse`, 148 named colors).
- `Colors/method_extends.mbt`: Explicit `pub extend` promotions for trait methods.
- `Colors/colors_test.mbt` & `Colors/unified_test.mbt`: Black-box test suites.

## Commands

```bash
moon fmt --check
moon check --deny-warn --target native
moon check --deny-warn --target js
moon test --target native
moon test --target js
./scripts/ci.sh
```

## Rules

- Keep zero FFI (`extern`) and zero external dependencies beyond `moonbitlang/core`.
- Keep all targets green (`native`, `js`, `wasm`).
- Run `moon info` and `moon fmt` after public API edits.
