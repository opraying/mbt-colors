///| Color space types and conversions (`RGBColor`, `LinearRGBColor`, `XYZColor`, `LUVColor`).
///
/// Adapted from `moonbit-community/colors` (MIT) and unified into `opraying/colors`
/// for shared use across `holt`, `ui`, `ui-native`, `fabric`, `tailwind`, and `motion`.

///|
/// RGB color type representing standard sRGB with gamma encoding.
/// Values are in the range `[0, 255]` for each component.
#derive(Eq, Debug)
#valtype
pub struct RGBColor {
  r : Int32
  g : Int32
  b : Int32
}

///|
/// LinearRGB color type representing linear RGB without gamma encoding.
/// Values are in the range `[0.0, 1.0]` for each component.
/// Ideal for lighting calculations and physically accurate blending.
#derive(Eq, Debug)
#valtype
pub struct LinearRGBColor {
  lr : Double
  lg : Double
  lb : Double
}

///|
/// XYZ color type representing CIE XYZ color space (D65).
/// Device-independent color space used as intermediate for conversions.
#derive(Eq, Debug)
#valtype
pub struct XYZColor {
  x : Double
  y : Double
  z : Double
}

///|
/// LUV color type representing CIE LUV color space (D65).
/// Perceptually uniform color space useful for color difference calculations.
#derive(Eq, Debug)
#valtype
pub struct LUVColor {
  l : Double
  u : Double
  v : Double
}

// Conversion traits for organizing the API

///|
pub trait ToRGB {
  fn to_rgb(Self) -> RGBColor
}

///|
pub trait ToLinearRGB {
  fn to_linear_rgb(Self) -> LinearRGBColor
}

///|
pub trait ToXYZ {
  fn to_xyz(Self) -> XYZColor
}

///|
pub trait ToLUV {
  fn to_luv(Self) -> LUVColor
}

///|
pub trait Blend {
  fn blend(Self, Self, Double) -> Self
}

// Trait implementations for RGBColor

///|
pub impl ToRGB for RGBColor with fn to_rgb(self) {
  self
}

///|
pub impl ToLinearRGB for RGBColor with fn to_linear_rgb(self) {
  rgb_to_linear(self)
}

///|
pub impl ToXYZ for RGBColor with fn to_xyz(self) {
  linear_to_xyz(rgb_to_linear(self))
}

///|
pub impl ToLUV for RGBColor with fn to_luv(self) {
  xyz_to_luv(linear_to_xyz(rgb_to_linear(self)))
}

///|
pub impl Blend for RGBColor with fn blend(self, other, mix) {
  rgb_blend(self, other, mix)
}

// Trait implementations for LinearRGBColor

///|
pub impl ToRGB for LinearRGBColor with fn to_rgb(self) {
  linear_to_rgb(self)
}

///|
pub impl ToLinearRGB for LinearRGBColor with fn to_linear_rgb(self) {
  self
}

///|
pub impl ToXYZ for LinearRGBColor with fn to_xyz(self) {
  linear_to_xyz(self)
}

///|
pub impl ToLUV for LinearRGBColor with fn to_luv(self) {
  xyz_to_luv(linear_to_xyz(self))
}

///|
pub impl Blend for LinearRGBColor with fn blend(self, other, mix) {
  linear_blend(self, other, mix)
}

// Trait implementations for XYZColor

///|
pub impl ToRGB for XYZColor with fn to_rgb(self) {
  linear_to_rgb(xyz_to_linear(self))
}

///|
pub impl ToLinearRGB for XYZColor with fn to_linear_rgb(self) {
  xyz_to_linear(self)
}

///|
pub impl ToXYZ for XYZColor with fn to_xyz(self) {
  self
}

///|
pub impl ToLUV for XYZColor with fn to_luv(self) {
  xyz_to_luv(self)
}

///|
pub impl Blend for XYZColor with fn blend(self, other, mix) {
  xyz_blend(self, other, mix)
}

// Trait implementations for LUVColor

///|
pub impl ToRGB for LUVColor with fn to_rgb(self) {
  linear_to_rgb(xyz_to_linear(luv_to_xyz(self)))
}

///|
pub impl ToLinearRGB for LUVColor with fn to_linear_rgb(self) {
  xyz_to_linear(luv_to_xyz(self))
}

///|
pub impl ToXYZ for LUVColor with fn to_xyz(self) {
  luv_to_xyz(self)
}

///|
pub impl ToLUV for LUVColor with fn to_luv(self) {
  self
}

///|
pub impl Blend for LUVColor with fn blend(self, other, mix) {
  luv_blend(self, other, mix)
}

///|
/// Constants for color space conversions
let srgb_to_xyz_matrix : Array[Array[Double]] = [
  [0.4124564, 0.3575761, 0.1804375],
  [0.2126729, 0.7151522, 0.0721750],
  [0.0193339, 0.1191920, 0.9503041],
]

///|
let xyz_to_srgb_matrix : Array[Array[Double]] = [
  [3.2404542, -1.5371385, -0.4985314],
  [-0.9692660, 1.8760108, 0.0415560],
  [0.0556434, -0.2040259, 1.0572252],
]

// D65 white point for LUV conversions

///|
let d65_white_x : Double = 95.047

///|
let d65_white_y : Double = 100.0

///|
let d65_white_z : Double = 108.883

///|
/// Clamp a `Double` between `min` and `max` (`NaN` maps to `min`).
fn clamp_d(value : Double, min : Double, max : Double) -> Double {
  if value.is_nan() || value < min {
    min
  } else if value > max {
    max
  } else {
    value
  }
}

///|
/// Clamp a `Double` to `[0.0, 1.0]`.
fn clamp01(value : Double) -> Double {
  clamp_d(value, 0.0, 1.0)
}

///|
/// sRGB gamma transfer function (sRGB -> linear).
pub fn srgb_to_linear(value : Double) -> Double {
  if value <= 0.04045 {
    value / 12.92
  } else {
    @math.pow((value + 0.055) / 1.055, 2.4)
  }
}

///|
/// Inverse sRGB gamma transfer function (linear -> sRGB).
pub fn linear_to_srgb(value : Double) -> Double {
  if value <= 0.0031308 {
    value * 12.92
  } else {
    1.055 * @math.pow(value, 1.0 / 2.4) - 0.055
  }
}

///|
/// Matrix multiplication helper for color space conversions.
fn apply_matrix(
  matrix : Array[Array[Double]],
  x : Double,
  y : Double,
  z : Double,
) -> (Double, Double, Double) {
  let r = matrix[0][0] * x + matrix[0][1] * y + matrix[0][2] * z
  let g = matrix[1][0] * x + matrix[1][1] * y + matrix[1][2] * z
  let b = matrix[2][0] * x + matrix[2][1] * y + matrix[2][2] * z
  (r, g, b)
}

// ============================================================================
// RGB Color Constructor and Methods
// ============================================================================

///|
/// Create a new RGB color with automatic clamping to `[0, 255]`.
pub fn rgb(r : Int32, g : Int32, b : Int32) -> RGBColor {
  let r_clamped = if r < 0 { 0 } else if r > 255 { 255 } else { r }
  let g_clamped = if g < 0 { 0 } else if g > 255 { 255 } else { g }
  let b_clamped = if b < 0 { 0 } else if b > 255 { 255 } else { b }
  { r: r_clamped, g: g_clamped, b: b_clamped, }
}

///|
fn rgb_to_linear(color : RGBColor) -> LinearRGBColor {
  let r_norm = color.r.to_double() / 255.0
  let g_norm = color.g.to_double() / 255.0
  let b_norm = color.b.to_double() / 255.0
  linear_rgb(
    srgb_to_linear(r_norm),
    srgb_to_linear(g_norm),
    srgb_to_linear(b_norm),
  )
}

///|
fn rgb_blend(color1 : RGBColor, color2 : RGBColor, mix : Double) -> RGBColor {
  let mix_clamped = clamp01(mix)
  let r = (color1.r.to_double() * (1.0 - mix_clamped) +
  color2.r.to_double() * mix_clamped +
  0.5).to_int()
  let g = (color1.g.to_double() * (1.0 - mix_clamped) +
  color2.g.to_double() * mix_clamped +
  0.5).to_int()
  let b = (color1.b.to_double() * (1.0 - mix_clamped) +
  color2.b.to_double() * mix_clamped +
  0.5).to_int()
  { r, g, b, }
}

// ============================================================================
// LinearRGB Color Constructor and Methods
// ============================================================================

///|
/// Create a new LinearRGB color with automatic clamping to `[0.0, 1.0]`.
pub fn linear_rgb(r : Double, g : Double, b : Double) -> LinearRGBColor {
  { lr: clamp01(r), lg: clamp01(g), lb: clamp01(b), }
}

///|
fn linear_to_rgb(color : LinearRGBColor) -> RGBColor {
  let r_gamma = linear_to_srgb(color.lr)
  let g_gamma = linear_to_srgb(color.lg)
  let b_gamma = linear_to_srgb(color.lb)
  rgb(
    (r_gamma * 255.0 + 0.5).to_int(),
    (g_gamma * 255.0 + 0.5).to_int(),
    (b_gamma * 255.0 + 0.5).to_int(),
  )
}

///|
fn linear_to_xyz(color : LinearRGBColor) -> XYZColor {
  let (x, y, z) = apply_matrix(srgb_to_xyz_matrix, color.lr, color.lg, color.lb)
  xyz(x, y, z)
}

///|
fn linear_blend(
  color1 : LinearRGBColor,
  color2 : LinearRGBColor,
  mix : Double,
) -> LinearRGBColor {
  let mix_clamped = clamp01(mix)
  linear_rgb(
    color1.lr * (1.0 - mix_clamped) + color2.lr * mix_clamped,
    color1.lg * (1.0 - mix_clamped) + color2.lg * mix_clamped,
    color1.lb * (1.0 - mix_clamped) + color2.lb * mix_clamped,
  )
}

///|
fn xyz_blend(color1 : XYZColor, color2 : XYZColor, mix : Double) -> XYZColor {
  let mix_clamped = clamp01(mix)
  xyz(
    color1.x * (1.0 - mix_clamped) + color2.x * mix_clamped,
    color1.y * (1.0 - mix_clamped) + color2.y * mix_clamped,
    color1.z * (1.0 - mix_clamped) + color2.z * mix_clamped,
  )
}

///|
fn luv_blend(color1 : LUVColor, color2 : LUVColor, mix : Double) -> LUVColor {
  let mix_clamped = clamp01(mix)
  luv(
    color1.l * (1.0 - mix_clamped) + color2.l * mix_clamped,
    color1.u * (1.0 - mix_clamped) + color2.u * mix_clamped,
    color1.v * (1.0 - mix_clamped) + color2.v * mix_clamped,
  )
}

// ============================================================================
// XYZ Color Constructor and Methods
// ============================================================================

///|
/// Create a new XYZ color.
pub fn xyz(x : Double, y : Double, z : Double) -> XYZColor {
  { x, y, z, }
}

///|
fn xyz_to_linear(color : XYZColor) -> LinearRGBColor {
  let (r, g, b) = apply_matrix(xyz_to_srgb_matrix, color.x, color.y, color.z)
  linear_rgb(r, g, b)
}

///|
fn xyz_to_luv(color : XYZColor) -> LUVColor {
  let u_prime = 4.0 * color.x / (color.x + 15.0 * color.y + 3.0 * color.z)
  let v_prime = 9.0 * color.y / (color.x + 15.0 * color.y + 3.0 * color.z)
  let u_prime_n = 4.0 *
    d65_white_x /
    (d65_white_x + 15.0 * d65_white_y + 3.0 * d65_white_z)
  let v_prime_n = 9.0 *
    d65_white_y /
    (d65_white_x + 15.0 * d65_white_y + 3.0 * d65_white_z)
  let y_ratio = color.y / d65_white_y
  let l = if y_ratio > 0.008856 {
    116.0 * @math.pow(y_ratio, 1.0 / 3.0) - 16.0
  } else {
    903.3 * y_ratio
  }
  let u = 13.0 * l * (u_prime - u_prime_n)
  let v = 13.0 * l * (v_prime - v_prime_n)
  luv(l, u, v)
}

// ============================================================================
// LUV Color Constructor and Methods
// ============================================================================

///|
/// Create a new LUV color.
pub fn luv(l : Double, u : Double, v : Double) -> LUVColor {
  { l, u, v, }
}

///|
fn luv_to_xyz(color : LUVColor) -> XYZColor {
  let u_prime_n = 4.0 *
    d65_white_x /
    (d65_white_x + 15.0 * d65_white_y + 3.0 * d65_white_z)
  let v_prime_n = 9.0 *
    d65_white_y /
    (d65_white_x + 15.0 * d65_white_y + 3.0 * d65_white_z)
  let y = if color.l > 8.0 {
    d65_white_y * @math.pow((color.l + 16.0) / 116.0, 3.0)
  } else {
    d65_white_y * color.l / 903.3
  }
  let u_prime = color.u / (13.0 * color.l) + u_prime_n
  let v_prime = color.v / (13.0 * color.l) + v_prime_n
  let x = y * 9.0 * u_prime / (4.0 * v_prime)
  let z = y * (12.0 - 3.0 * u_prime - 20.0 * v_prime) / (4.0 * v_prime)
  xyz(x, y, z)
}

///|
pub impl Show for RGBColor with fn output(self, logger) {
  logger.write_string(@debug.render(self.to_repr(), max_depth=2147483647))
}

///|
pub impl Show for LinearRGBColor with fn output(self, logger) {
  logger.write_string(@debug.render(self.to_repr(), max_depth=2147483647))
}

///|
pub impl Show for XYZColor with fn output(self, logger) {
  logger.write_string(@debug.render(self.to_repr(), max_depth=2147483647))
}

///|
pub impl Show for LUVColor with fn output(self, logger) {
  logger.write_string(@debug.render(self.to_repr(), max_depth=2147483647))
}
