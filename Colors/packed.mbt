///| Packed `0xRRGGBBAA` sRGB `Color` and zero-allocation `UInt32` color helpers.
///
/// Unified from `holt/core/color` and `opraying/tailwind/TailwindTokens`.

///|
/// An sRGB color packed as `0xRRGGBBAA`.
/// Used by style ops, layout/mount patches, Tailwind tokens, and native bridges.
#derive(Eq, Hash, Debug)
#valtype
pub(all) struct Color {
  packed : UInt32
}

///|
/// Pack RGBA channels (`0..255`, clamped) into `0xRRGGBBAA` `UInt32`.
pub fn rgba_u32(r : Int32, g : Int32, b : Int32, a~ : Int32 = 255) -> UInt32 {
  let rc = r.clamp(min=0, max=255).reinterpret_as_uint()
  let gc = g.clamp(min=0, max=255).reinterpret_as_uint()
  let bc = b.clamp(min=0, max=255).reinterpret_as_uint()
  let ac = a.clamp(min=0, max=255).reinterpret_as_uint()
  (rc << 24) | (gc << 16) | (bc << 8) | ac
}

///|
/// Convert `0xRRGGBB` RGB + alpha (`0..255`) to `0xRRGGBBAA`.
pub fn rgb_u32(rgb : UInt32, a~ : Int32 = 255) -> UInt32 {
  let ac = a.clamp(min=0, max=255).reinterpret_as_uint()
  ((rgb & 0xFFFFFFU) << 8) | ac
}

///|
/// Scale a `0xRRGGBBAA` color's alpha channel by `factor` (`0.0..=1.0`).
pub fn rgba_u32_with_alpha(rgba : UInt32, factor : Double) -> UInt32 {
  let a = (rgba & 0xFFU).reinterpret_as_int().to_double()
  let next_a = (a * clamp01(factor)).round().to_int().clamp(min=0, max=255)
  (rgba & 0xFFFFFF00U) | next_a.reinterpret_as_uint()
}

///|
/// Format `0xRRGGBBAA` `UInt32` as a CSS color string (`rgb(...)` or `rgba(...)`).
pub fn rgba_u32_to_css(rgba : UInt32) -> String {
  let r = ((rgba >> 24) & 0xFFU).reinterpret_as_int()
  let g = ((rgba >> 16) & 0xFFU).reinterpret_as_int()
  let b = ((rgba >> 8) & 0xFFU).reinterpret_as_int()
  let a = (rgba & 0xFFU).reinterpret_as_int()
  if a >= 255 {
    "rgb(\{r}, \{g}, \{b})"
  } else {
    let alpha = (a.to_double() / 255.0 * 1000.0).round() / 1000.0
    "rgba(\{r}, \{g}, \{b}, \{alpha})"
  }
}

///|
fn u32_hex_byte_lower(n : UInt32) -> String {
  let hi = (n >> 4) & 0xFU
  let lo = n & 0xFU
  let hex_ch = fn(d : UInt32) -> Char {
    if d < 10U {
      Int32::unsafe_to_char(48 + d.reinterpret_as_int())
    } else {
      Int32::unsafe_to_char(87 + d.reinterpret_as_int())
    }
  }
  let buf = StringBuilder()
  buf.write_char(hex_ch(hi))
  buf.write_char(hex_ch(lo))
  buf.to_string()
}

///|
fn u32_hex_byte_upper(n : UInt32) -> String {
  let hi = (n >> 4) & 0xFU
  let lo = n & 0xFU
  let hex_ch = fn(d : UInt32) -> Char {
    if d < 10U {
      Int32::unsafe_to_char(48 + d.reinterpret_as_int())
    } else {
      Int32::unsafe_to_char(55 + d.reinterpret_as_int())
    }
  }
  let buf = StringBuilder()
  buf.write_char(hex_ch(hi))
  buf.write_char(hex_ch(lo))
  buf.to_string()
}

///|
/// Format `0xRRGGBBAA` `UInt32` as lowercase `#rrggbb` (when opaque) or `#rrggbbaa`.
pub fn rgba_u32_to_hex(rgba : UInt32) -> String {
  let r = (rgba >> 24) & 0xFFU
  let g = (rgba >> 16) & 0xFFU
  let b = (rgba >> 8) & 0xFFU
  let a = rgba & 0xFFU
  if a == 255U {
    "#" + u32_hex_byte_lower(r) + u32_hex_byte_lower(g) + u32_hex_byte_lower(b)
  } else {
    "#" +
    u32_hex_byte_lower(r) +
    u32_hex_byte_lower(g) +
    u32_hex_byte_lower(b) +
    u32_hex_byte_lower(a)
  }
}

///|
/// Wrap a packed `0xRRGGBBAA` `UInt32`.
pub fn Color::from_packed(packed : UInt32) -> Color {
  { packed, }
}

///|
/// Construct from 8-bit channels (`0..255`).
pub fn Color::rgba(
  r~ : Int32,
  g~ : Int32,
  b~ : Int32,
  a~ : Int32 = 255,
) -> Color {
  { packed: rgba_u32(r, g, b, a~), }
}

///|
/// Opaque RGB from 8-bit channels (`a = 255`).
pub fn Color::rgb(r~ : Int32, g~ : Int32, b~ : Int32) -> Color {
  Color::rgba(r~, g~, b~, a=255)
}

///|
/// Opaque color from `0xRRGGBB`.
pub fn Color::from_rgb_hex(hex : UInt32) -> Color {
  { packed: rgb_u32(hex, a=255), }
}

///|
/// From `0xRRGGBBAA`.
pub fn Color::from_rgba_hex(hex : UInt32) -> Color {
  { packed: hex, }
}

///|
/// Construct from an `RGBColor` (`0..255`) and optional alpha (`0..255`).
pub fn Color::from_rgb_color(c : RGBColor, a~ : Int32 = 255) -> Color {
  Color::rgba(r=c.r, g=c.g, b=c.b, a~)
}

///|
/// Construct from normalized `[0.0, 1.0]` `Rgba`.
pub fn Color::from_rgba(c : Rgba) -> Color {
  c.to_color()
}

///|
/// Parse a CSS Color 4 string into a packed `Color`.
pub fn Color::parse(s : StringView) -> Color? {
  parse_css_color(s).map(fn(u) { { packed: u, } })
}

///|
pub fn Color::transparent() -> Color {
  { packed: 0x00000000U, }
}

///|
pub fn Color::black() -> Color {
  { packed: 0x000000FFU, }
}

///|
pub fn Color::white() -> Color {
  { packed: 0xFFFFFFFFU, }
}

///|
pub fn Color::is_transparent(self : Color) -> Bool {
  (self.packed & 0xFFU) == 0U
}

///|
pub fn Color::is_opaque(self : Color) -> Bool {
  (self.packed & 0xFFU) == 0xFFU
}

///|
pub fn Color::r(self : Color) -> Int32 {
  ((self.packed >> 24) & 0xFFU).reinterpret_as_int()
}

///|
pub fn Color::g(self : Color) -> Int32 {
  ((self.packed >> 16) & 0xFFU).reinterpret_as_int()
}

///|
pub fn Color::b(self : Color) -> Int32 {
  ((self.packed >> 8) & 0xFFU).reinterpret_as_int()
}

///|
pub fn Color::a(self : Color) -> Int32 {
  (self.packed & 0xFFU).reinterpret_as_int()
}

///|
/// Alpha channel normalized to `[0.0, 1.0]`.
pub fn Color::alpha_f(self : Color) -> Double {
  self.a().to_double() / 255.0
}

///|
/// Scale the packed alpha by `factor` (clamped to `0..=1`), preserving RGB.
pub fn Color::with_alpha(self : Color, factor : Double) -> Color {
  { packed: rgba_u32_with_alpha(self.packed, factor), }
}

///|
/// Replace the alpha channel with an explicit byte `0..255`.
pub fn Color::set_alpha(self : Color, a : Int32) -> Color {
  let ac = a.clamp(min=0, max=255).reinterpret_as_uint()
  { packed: (self.packed & 0xFFFFFF00U) | ac, }
}

///|
/// Uppercase `#RRGGBB`, or `#RRGGBBAA` when not opaque.
pub fn Color::to_hex(self : Color) -> String {
  let r = (self.packed >> 24) & 0xFFU
  let g = (self.packed >> 16) & 0xFFU
  let b = (self.packed >> 8) & 0xFFU
  let a = self.packed & 0xFFU
  let body = u32_hex_byte_upper(r) +
    u32_hex_byte_upper(g) +
    u32_hex_byte_upper(b)
  if a == 255U {
    "#" + body
  } else {
    "#" + body + u32_hex_byte_upper(a)
  }
}

///|
/// Lowercase `#rrggbb`, or `#rrggbbaa` when not opaque.
pub fn Color::to_hex_lower(self : Color) -> String {
  rgba_u32_to_hex(self.packed)
}

///|
/// Format as CSS `rgb(...)` or `rgba(...)`.
pub fn Color::to_css(self : Color) -> String {
  rgba_u32_to_css(self.packed)
}

///|
/// Convert to normalized `[0.0, 1.0]` `Rgba`.
pub fn Color::to_rgba(self : Color) -> Rgba {
  {
    r: self.r().to_double() / 255.0,
    g: self.g().to_double() / 255.0,
    b: self.b().to_double() / 255.0,
    a: self.a().to_double() / 255.0,
  }
}

///|
/// Linearly interpolate two packed colors in sRGB space (including alpha).
pub fn Color::lerp(self : Color, other : Color, t : Double) -> Color {
  let u = clamp01(t)
  let r = (self.r().to_double() + (other.r() - self.r()).to_double() * u)
    .round()
    .to_int()
  let g = (self.g().to_double() + (other.g() - self.g()).to_double() * u)
    .round()
    .to_int()
  let b = (self.b().to_double() + (other.b() - self.b()).to_double() * u)
    .round()
    .to_int()
  let a = (self.a().to_double() + (other.a() - self.a()).to_double() * u)
    .round()
    .to_int()
  Color::rgba(r~, g~, b~, a~)
}

///|
/// Perceptually smooth interpolation in OKLab space (premultiplied alpha).
pub fn Color::lerp_oklab(self : Color, other : Color, t : Double) -> Color {
  self.to_rgba().lerp_oklab(other.to_rgba(), t).to_color()
}

///|
/// WCAG 2.1 relative luminance in `[0.0, 1.0]`.
pub fn Color::relative_luminance(self : Color) -> Double {
  let lin = self.to_linear_rgb()
  0.2126 * lin.lr + 0.7152 * lin.lg + 0.0722 * lin.lb
}

///|
/// WCAG 2.1 contrast ratio in `[1.0, 21.0]`.
pub fn Color::contrast_ratio(self : Color, other : Color) -> Double {
  let l1 = self.relative_luminance()
  let l2 = other.relative_luminance()
  let (hi, lo) = if l1 >= l2 { (l1, l2) } else { (l2, l1) }
  (hi + 0.05) / (lo + 0.05)
}

// Trait implementations for Color

///|
pub impl ToRGB for Color with fn to_rgb(self) {
  rgb(self.r(), self.g(), self.b())
}

///|
pub impl ToLinearRGB for Color with fn to_linear_rgb(self) {
  rgb_to_linear(rgb(self.r(), self.g(), self.b()))
}

///|
pub impl ToXYZ for Color with fn to_xyz(self) {
  linear_to_xyz(rgb_to_linear(rgb(self.r(), self.g(), self.b())))
}

///|
pub impl ToLUV for Color with fn to_luv(self) {
  xyz_to_luv(linear_to_xyz(rgb_to_linear(rgb(self.r(), self.g(), self.b()))))
}

///|
pub impl Blend for Color with fn blend(self, other, mix) {
  self.lerp(other, mix)
}

///|
pub impl Show for Color with fn output(self, logger) {
  logger.write_string(@debug.render(self.to_repr(), max_depth=2147483647))
}
