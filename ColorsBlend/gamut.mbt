///| CSS Color 4 perceptual gamut mapping in OKLCH space (`to_gamut`, `in_gamut`).

///|
fn clamp01(v : Double) -> Double {
  if v < 0.0 {
    0.0
  } else if v > 1.0 {
    1.0
  } else {
    v
  }
}

///|
fn clip_wide(c : @Colors.WideColor) -> @Colors.WideColor {
  match c.space {
    @Colors.XyzD65 | @Colors.XyzD50 | @Colors.ExtendedSrgb => c
    _ =>
      @Colors.WideColor::new(
        c.space,
        clamp01(c.c0),
        clamp01(c.c1),
        clamp01(c.c2),
        alpha=c.alpha,
      )
  }
}

///|
/// Return `true` if `c` falls within the gamut of `target`.
pub fn in_gamut(
  c : @Colors.WideColor,
  target : @Colors.ColorSpace,
  eps~ : Double = 1.0e-5,
) -> Bool {
  c.to_space(target).in_gamut(eps~)
}

///|
/// Map a wide-gamut color into `target` using the CSS Color 4 OKLCH binary-search
/// chroma-reduction algorithm (preserving lightness & hue, avoiding clip hue shifts).
pub fn to_gamut(
  c : @Colors.WideColor,
  target : @Colors.ColorSpace,
) -> @Colors.WideColor {
  let converted = c.to_space(target)
  if converted.in_gamut() {
    return clip_wide(converted)
  }
  let ok = c.to_oklch()
  if ok.l >= 100.0 {
    return @Colors.WideColor::new(target, 1.0, 1.0, 1.0, alpha=c.alpha)
  }
  if ok.l <= 0.0 {
    return @Colors.WideColor::new(target, 0.0, 0.0, 0.0, alpha=c.alpha)
  }
  let jnd = 0.02
  let eps = 1.0e-4
  let ok_l = ok.l / 100.0
  let rad = ok.h * @math.PI / 180.0
  let cos_h = @math.cos(rad)
  let sin_h = @math.sin(rad)
  // Gamma transfer functions are strictly monotonic with f(0)=0, f(1)=1,
  // so checking in-gamut in linear space avoids 3× pow(x, 1/2.4) per iteration!
  let check_space : @Colors.ColorSpace = match target {
    @Colors.Srgb => @Colors.LinearSrgb
    @Colors.DisplayP3 => @Colors.LinearDisplayP3
    _ => target
  }
  let mut lo = 0.0
  let mut hi = ok.c
  for _ in 0..<14 {
    if hi - lo <= eps {
      break
    }
    let mid = (lo + hi) * 0.5
    let cur_ok : @Colors.Oklab = {
      l: ok_l,
      a: mid * cos_h,
      b: mid * sin_h,
      alpha: ok.a,
    }
    let cand = @Colors.WideColor::from_oklab(cur_ok, target=check_space)
    if cand.in_gamut() {
      lo = mid
    } else {
      if hi - lo < 0.05 {
        let clipped = clip_wide(cand)
        let de = delta_e_ok_oklab(cur_ok, clipped.to_oklab())
        if de < jnd && jnd - de < eps {
          return clip_wide(clipped.to_space(target))
        }
      }
      hi = mid
    }
  }
  clip_wide(
    @Colors.WideColor::from_oklab(
      { l: ok_l, a: lo * cos_h, b: lo * sin_h, alpha: ok.a, },
      target~,
    ),
  )
}

///|
/// Perceptually map a wide-gamut color into sRGB `Rgba`.
pub fn to_srgb_gamut(c : @Colors.WideColor) -> @Colors.Rgba {
  to_gamut(c, @Colors.Srgb).to_rgba_clipped()
}

///|
/// Perceptually map a wide-gamut color into Display P3 `WideColor`.
pub fn to_p3_gamut(c : @Colors.WideColor) -> @Colors.WideColor {
  to_gamut(c, @Colors.DisplayP3)
}
