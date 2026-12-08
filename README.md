# opraying/colors

Zero-FFI pure-MoonBit color library (`native + wasm + js`) shared across the `opraying/*` ecosystem (`holt`, `ui`, `ui-native`, `fabric`, `tailwind`, and `motion`).

Combines:
- **Color space conversions & traits** adapted from [`moonbit-community/colors`](https://github.com/moonbit-community/colors) (MIT): `RGBColor`, `LinearRGBColor`, `XYZColor`, `LUVColor`, `ToRGB`, `ToLinearRGB`, `ToXYZ`, `ToLUV`, `Blend`, gamma correction (`srgb_to_linear`, `linear_to_srgb`), and D65 matrices.
- **Packed `0xRRGGBBAA` `Color`** (unified from `holt/core/color` and `opraying/tailwind/TailwindTokens`) plus zero-allocation `UInt32` helpers (`rgba_u32`, `rgb_u32`, `rgba_u32_with_alpha`, `rgba_u32_to_css`, `rgba_u32_to_hex`).
- **Normalized `[0.0, 1.0]` `Rgba`** (compatible with `opraying/fabric/Fabric::ColorRGBA`, `opraying/motion/MotionCore::Color`, and `holt/ui/base/state`).
- **Perceptual & design spaces**: `Hsv`, `Hsl`, `Oklab`, `Oklch`, perceptual `lerp_oklab` / `lerp_linear`, and hue-preserving `ColorModel` for color pickers.
- **CSS Color 4 parser & formatter**: `#rgb`/`#rgba`/`#rrggbb`/`#rrggbbaa`, `rgb()`/`rgba()`, `hsl()`/`hsla()`, `oklch()`, `oklab()`, `lab()`, `lch()`, `hwb()`, `color-mix()`, and all 148 standard CSS named colors.
- **Accessibility**: WCAG 2.1 `relative_luminance` and `contrast_ratio`.

## Quick Start

```moonbit
// moon.mod
import {
  "opraying/colors@0.1.0",
}

// moon.pkg
import {
  "opraying/colors/Colors",
}
```

```moonbit
let c = @Colors.Color::parse("oklch(0.65 0.2 260)").unwrap()
let mid = c.lerp_oklab(@Colors.Color::from_rgb_hex(0xFF6B6B), 0.5)
let ratio = mid.contrast_ratio(@Colors.Color::white())
```

## Build & Test

```bash
./scripts/ci.sh
```

## License

Apache-2.0 (see [LICENSE](LICENSE)). Color space types `RGBColor`, `LinearRGBColor`, `XYZColor`, `LUVColor` and conversion traits are adapted from `moonbit-community/colors` under the MIT License.
