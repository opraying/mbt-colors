///| Stripe-inspired Accessible Color System (OKLCH/CIELAB perceptual contrast
/// solver, uniform lightness scales, contrast matrices) combined with a
/// Codex-style parametric surface & semantic theme generator (`ThemeSeed` ->
/// `SurfaceScheme`).

///|
/// A single solved step in a Stripe-style contrast-targeted accessible scale.
#derive(Eq, Debug)
pub(all) struct AccessibleScaleStep {
  name : String
  target_contrast : Double
  color : @Colors.Color
  oklch_l : Double
  oklch_c : Double
  oklch_h : Double
  lab_l : Double
  wcag_vs_bg : Double
  apca_vs_bg : Double
  level : WcagLevel
}

///|
/// A complete Stripe-style accessible color scale where every step is solved
/// in perceptual OKLCH space to hit a target WCAG contrast ratio against
/// `background`.
#derive(Eq, Debug)
pub(all) struct AccessibleScale {
  name : String
  seed : @Colors.Color
  background : @Colors.Color
  steps : Array[AccessibleScaleStep]
}

///|
/// Default 10-step Stripe-inspired contrast targets (`50`..`900`).
/// Step `400` crosses WCAG AA Large / UI (`3.0:1`), `500` crosses WCAG AA Text
/// (`4.5:1`), and `700` crosses WCAG AAA Text (`7.0:1`) for every hue.
pub fn default_accessible_targets() -> Array[(String, Double)] {
  [
    ("50", 1.06),
    ("100", 1.18),
    ("200", 1.48),
    ("300", 2.10),
    ("400", 3.05),
    ("500", 4.55),
    ("600", 6.00),
    ("700", 7.10),
    ("800", 9.60),
    ("900", 13.00),
  ]
}

///|
/// Solve an OKLCH lightness `L` (with sRGB gamut mapping) so that the resulting
/// color achieves `target_ratio` WCAG contrast against `background`, preserving
/// the seed's hue and chroma as closely as possible.
///
/// When `prefer_darker` is omitted, the solver automatically moves darker on
/// light backgrounds (`bg_lum >= 0.1791287847`) and lighter on dark backgrounds.
pub fn solve_for_contrast(
  seed : @Colors.Rgba,
  background : @Colors.Rgba,
  target_ratio : Double,
  prefer_darker? : Bool,
) -> @Colors.Rgba {
  let target = if target_ratio < 1.0 { 1.0 } else { target_ratio }
  let ok = seed.to_oklch()
  let bg_lum = relative_luminance(background)
  let go_darker = match prefer_darker {
    Some(d) => d
    None => bg_lum >= 0.1791287847477921
  }
  let bg_ok = background.to_oklch()
  // Chroma gently tapers at extreme lightnesses so very light/dark steps stay clean.
  let eval = fn(l : Double) -> (@Colors.Rgba, Double) {
    let dist_edge = if l < 50.0 { l / 50.0 } else { (100.0 - l) / 50.0 }
    let taper = if dist_edge < 0.25 {
      0.30 + 0.70 * (dist_edge / 0.25)
    } else {
      1.0
    }
    let candidate = @ColorsBlend.to_srgb_gamut(
      @Colors.WideColor::from_oklch({ l, c: ok.c * taper, h: ok.h, a: 1.0, }),
    )
    let ratio = wcag_contrast(candidate, background)
    (candidate, ratio)
  }
  // Search interval [l_near_bg, l_far_from_bg]
  let mut lo = bg_ok.l
  let mut hi = if go_darker { 0.0 } else { 100.0 }
  let (far_c, far_r) = eval(hi)
  if far_r <= target {
    return far_c
  }
  let mut best_c = far_c
  let mut best_err = (far_r - target).abs()
  for _ in 0..<18 {
    let mid = 0.5 * (lo + hi)
    let (c, r) = eval(mid)
    let err = (r - target).abs()
    if err < best_err ||
      (r >= target && wcag_contrast(best_c, background) < target) {
      best_c = c
      best_err = err
    }
    if r < target {
      lo = mid
    } else {
      hi = mid
    }
  }
  // Prefer the upper side (`hi`) when `best_c` is slightly below target by rounding.
  if wcag_contrast(best_c, background) < target {
    let (hi_c, hi_r) = eval(hi)
    if hi_r >= target {
      return hi_c
    }
  }
  best_c
}

///|
/// Generate a Stripe-style perceptually uniform, WCAG-contrast-targeted scale
/// from `seed` against `background`.
pub fn generate_accessible_scale(
  seed : @Colors.Rgba,
  background : @Colors.Rgba,
  targets? : Array[(String, Double)],
  name~ : String = "scale",
) -> AccessibleScale {
  let pairs = match targets {
    Some(t) => t
    None => default_accessible_targets()
  }
  let steps : Array[AccessibleScaleStep] = []
  for pair in pairs {
    let (step_name, target_contrast) = pair
    let solved = solve_for_contrast(seed, background, target_contrast)
    let col = solved.to_color()
    let solved_rgba = col.to_rgba()
    let ok = solved_rgba.to_oklch()
    let lab = solved_rgba.to_lab()
    let wcag = wcag_contrast(solved_rgba, background)
    let apca = contrast_apca(text=solved_rgba, bg=background)
    let level = wcag_level(solved_rgba, background)
    steps.push({
      name: step_name,
      target_contrast,
      color: col,
      oklch_l: ok.l,
      oklch_c: ok.c,
      oklch_h: ok.h,
      lab_l: lab.l,
      wcag_vs_bg: wcag,
      apca_vs_bg: apca,
      level,
    })
  }
  { name, seed: seed.to_color(), background: background.to_color(), steps, }
}

///|
/// Generate a naive HSL lightness ramp (from `96%` down to `14%`) for side-by-side
/// educational comparison with perceptual OKLCH / CIELAB scales (as shown in
/// Stripe's "Designing accessible color systems" article).
pub fn hsl_naive_scale(
  seed : @Colors.Rgba,
  steps~ : Int32 = 10,
) -> Array[@Colors.Color] {
  let n = if steps < 2 { 2 } else { steps }
  let hsl = seed.to_hsl()
  let out : Array[@Colors.Color] = []
  for i in 0..<n {
    let t = i.to_double() / (n - 1).to_double()
    let l = 96.0 - t * 82.0
    out.push(
      ({ h: hsl.h, s: hsl.s, l, a: 1.0, } : @Colors.Hsl).to_rgba().to_color(),
    )
  }
  out
}

///|
/// Compute the full `N x N` WCAG contrast ratio matrix for a list of colors.
pub fn contrast_matrix(palette : Array[@Colors.Color]) -> Array[Array[Double]] {
  let n = palette.length()
  let rgbas : Array[@Colors.Rgba] = []
  for c in palette {
    rgbas.push(c.to_rgba())
  }
  let mat : Array[Array[Double]] = []
  for i in 0..<n {
    let row : Array[Double] = []
    for j in 0..<n {
      row.push(wcag_contrast(rgbas[i], rgbas[j]))
    }
    mat.push(row)
  }
  mat
}

///|
/// Parametric seed for generating a complete Codex-style surface & semantic
/// color scheme enhanced with Stripe OKLCH perceptual mixing and WCAG contrast
/// guarantees.
#derive(Eq, Debug)
pub(all) struct ThemeSeed {
  accent : @Colors.Color
  surface : @Colors.Color
  ink : @Colors.Color
  contrast : Double
  is_dark : Bool
  success : @Colors.Color
  warning : @Colors.Color
  danger : @Colors.Color
  info : @Colors.Color
  enforce_wcag : Bool
}

///|
/// Construct a light-mode `ThemeSeed` with sensible Codex + Stripe defaults.
pub fn ThemeSeed::light(
  accent~ : @Colors.Color,
  surface~ : @Colors.Color = @Colors.Color::rgb(r=255, g=255, b=255),
  ink~ : @Colors.Color = @Colors.Color::rgb(r=15, g=23, b=42),
  contrast~ : Double = 55.0,
  success~ : @Colors.Color = @Colors.Color::rgb(r=22, g=163, b=74),
  warning~ : @Colors.Color = @Colors.Color::rgb(r=217, g=119, b=6),
  danger~ : @Colors.Color = @Colors.Color::rgb(r=225, g=29, b=72),
  info~ : @Colors.Color = @Colors.Color::rgb(r=124, g=58, b=237),
  enforce_wcag~ : Bool = true,
) -> ThemeSeed {
  {
    accent,
    surface,
    ink,
    contrast: contrast.max(0.0).min(100.0),
    is_dark: false,
    success,
    warning,
    danger,
    info,
    enforce_wcag,
  }
}

///|
/// Construct a dark-mode `ThemeSeed` with sensible Codex + Stripe defaults.
pub fn ThemeSeed::dark(
  accent~ : @Colors.Color,
  surface~ : @Colors.Color = @Colors.Color::rgb(r=17, g=19, b=24),
  ink~ : @Colors.Color = @Colors.Color::rgb(r=241, g=245, b=249),
  contrast~ : Double = 60.0,
  success~ : @Colors.Color = @Colors.Color::rgb(r=34, g=197, b=94),
  warning~ : @Colors.Color = @Colors.Color::rgb(r=245, g=158, b=11),
  danger~ : @Colors.Color = @Colors.Color::rgb(r=244, g=63, b=94),
  info~ : @Colors.Color = @Colors.Color::rgb(r=167, g=139, b=250),
  enforce_wcag~ : Bool = true,
) -> ThemeSeed {
  {
    accent,
    surface,
    ink,
    contrast: contrast.max(0.0).min(100.0),
    is_dark: true,
    success,
    warning,
    danger,
    info,
    enforce_wcag,
  }
}

///|
/// Single foreground/background accessibility audit entry.
#derive(Eq, Debug)
pub(all) struct ContrastAuditEntry {
  pair : String
  fg : @Colors.Color
  bg : @Colors.Color
  wcag : Double
  apca : Double
  level : WcagLevel
  required : Double
  passed : Bool
}

///|
/// Complete Codex-topology + Stripe-accessible semantic color scheme.
#derive(Eq, Debug)
pub(all) struct SurfaceScheme {
  seed : ThemeSeed
  // Surfaces
  surface : @Colors.Color
  surface_under : @Colors.Color
  panel : @Colors.Color
  elevated_primary : @Colors.Color
  elevated_secondary : @Colors.Color
  control : @Colors.Color
  editor : @Colors.Color
  // Text & icons
  text_primary : @Colors.Color
  text_secondary : @Colors.Color
  text_tertiary : @Colors.Color
  text_accent : @Colors.Color
  icon_primary : @Colors.Color
  icon_secondary : @Colors.Color
  icon_tertiary : @Colors.Color
  icon_accent : @Colors.Color
  // Borders & scrim
  border_light : @Colors.Color
  border : @Colors.Color
  border_heavy : @Colors.Color
  border_focus : @Colors.Color
  scrim : @Colors.Color
  // Accent & buttons
  accent : @Colors.Color
  on_accent : @Colors.Color
  accent_bg : @Colors.Color
  accent_bg_hover : @Colors.Color
  accent_bg_active : @Colors.Color
  button_primary : @Colors.Color
  on_button_primary : @Colors.Color
  button_secondary : @Colors.Color
  on_button_secondary : @Colors.Color
  // Semantics
  success : @Colors.Color
  on_success : @Colors.Color
  success_soft : @Colors.Color
  warning : @Colors.Color
  on_warning : @Colors.Color
  warning_soft : @Colors.Color
  danger : @Colors.Color
  on_danger : @Colors.Color
  danger_soft : @Colors.Color
  info : @Colors.Color
  on_info : @Colors.Color
  info_soft : @Colors.Color
  selection : @Colors.Color
  // Perceptual accessible scales
  accent_scale : AccessibleScale
  neutral_scale : AccessibleScale
  success_scale : AccessibleScale
  warning_scale : AccessibleScale
  danger_scale : AccessibleScale
}

///|
fn normalize_codex_contrast(input : Double, is_dark : Bool) -> Double {
  let default_c = if is_dark { 60.0 } else { 55.0 }
  let base = default_c / 100.0
  let adjusted = input / 100.0 + (input - default_c) / 60.0 * 0.7
  if input <= default_c {
    adjusted.max(0.0)
  } else {
    (base + (adjusted - base) * 2.0).min(2.5)
  }
}

///|
fn mix_ok(a : @Colors.Color, b : @Colors.Color, t : Double) -> @Colors.Color {
  a.lerp_oklab(b, t.max(0.0).min(1.0))
}

///|
fn pick_on_color(bg : @Colors.Color, enforce_wcag : Bool) -> @Colors.Color {
  let bg_rgba = bg.to_rgba()
  let white = @Colors.Color::rgb(r=255, g=255, b=255)
  let near_black = @Colors.Color::rgb(r=16, g=16, b=20)
  let c_white = wcag_contrast(white.to_rgba(), bg_rgba)
  let c_black = wcag_contrast(near_black.to_rgba(), bg_rgba)
  let chosen = if c_white >= c_black { white } else { near_black }
  if enforce_wcag {
    ensure_contrast(chosen.to_rgba(), bg_rgba, min_ratio=4.5).to_color()
  } else {
    chosen
  }
}

///|
fn ensure_or_keep(
  fg : @Colors.Color,
  bg : @Colors.Color,
  min_ratio : Double,
  enforce : Bool,
) -> @Colors.Color {
  if !enforce {
    return fg
  }
  let fg_rgba = fg.to_rgba()
  let bg_rgba = bg.to_rgba()
  if wcag_contrast(fg_rgba, bg_rgba) >= min_ratio {
    fg
  } else {
    solve_for_contrast(fg_rgba, bg_rgba, min_ratio).to_color()
  }
}

///|
/// Generate a full `SurfaceScheme` from a `ThemeSeed`, blending Codex's
/// surface/contrast hierarchy with Stripe's OKLCH perceptual mixing and WCAG
/// contrast enforcement.
pub fn generate_surface_scheme(seed : ThemeSeed) -> SurfaceScheme {
  let c = normalize_codex_contrast(seed.contrast, seed.is_dark)
  let white = @Colors.Color::rgb(r=255, g=255, b=255)
  let black = @Colors.Color::rgb(r=0, g=0, b=0)
  let surface = seed.surface
  let ink = seed.ink
  let accent = seed.accent
  let surface_rgba = surface.to_rgba()

  // Surfaces (Codex hierarchy, mixed in perceptual OKLab)
  let default_c = if seed.is_dark { 60.0 } else { 55.0 }
  let under_weight = if seed.is_dark {
    (0.16 + (seed.contrast - default_c) * 0.0015).max(0.04).min(0.40)
  } else {
    (0.04 + (seed.contrast - default_c) * 0.0012).max(0.015).min(0.16)
  }
  let surface_under = if seed.is_dark {
    mix_ok(surface, black, under_weight)
  } else {
    mix_ok(surface, ink, under_weight)
  }
  let panel = if seed.is_dark {
    mix_ok(surface, ink, (0.03 + c * 0.03).min(0.18))
  } else {
    mix_ok(surface, white, (0.18 + c * 0.008).min(0.45))
  }
  let elevated_primary = if seed.is_dark {
    mix_ok(surface, ink, (0.08 + c * 0.06).min(0.24))
  } else {
    mix_ok(surface, white, (0.16 + c * 0.12).min(0.60))
  }
  let elevated_secondary = if seed.is_dark {
    mix_ok(surface, ink, (0.04 + c * 0.04).min(0.16))
  } else {
    mix_ok(surface, ink, (0.03 + c * 0.025).min(0.10))
  }
  let control = if seed.is_dark {
    mix_ok(surface, ink, (0.06 + c * 0.045).min(0.20))
  } else {
    mix_ok(surface, ink, (0.02 + c * 0.02).min(0.08))
  }
  let editor = if seed.is_dark {
    mix_ok(surface, ink, 0.07)
  } else {
    mix_ok(surface, white, 0.12)
  }

  // Text & icons (contrast-enforced when `enforce_wcag` is true)
  let text_primary = ensure_or_keep(ink, surface, 7.0, seed.enforce_wcag)
  let raw_text_secondary = mix_ok(
    surface,
    ink,
    (0.62 + c * 0.09).max(0.45).min(0.85),
  )
  let text_secondary = ensure_or_keep(
    raw_text_secondary,
    surface,
    4.5,
    seed.enforce_wcag,
  )
  let raw_text_tertiary = mix_ok(
    surface,
    ink,
    (0.44 + c * 0.09).max(0.32).min(0.72),
  )
  let text_tertiary = ensure_or_keep(
    raw_text_tertiary,
    surface,
    3.0,
    seed.enforce_wcag,
  )
  let raw_text_accent = if seed.is_dark {
    mix_ok(accent, white, (0.24 + c * 0.10).min(0.48))
  } else {
    accent
  }
  let text_accent = ensure_or_keep(
    raw_text_accent,
    surface,
    4.5,
    seed.enforce_wcag,
  )

  let icon_primary = text_primary
  let icon_secondary = text_secondary
  let icon_tertiary = text_tertiary
  let icon_accent = text_accent

  // Borders & scrim
  let border_light = mix_ok(surface, ink, (0.06 + c * 0.03).min(0.20))
  let border = mix_ok(surface, ink, (0.11 + c * 0.05).min(0.30))
  let border_heavy = mix_ok(surface, ink, (0.18 + c * 0.07).min(0.42))
  let border_focus = ensure_or_keep(accent, surface, 3.0, seed.enforce_wcag)
  let scrim = if seed.is_dark {
    black.with_alpha(0.55)
  } else {
    @Colors.Color::rgb(r=15, g=23, b=42).with_alpha(0.22)
  }

  // Accent & buttons
  let on_accent = pick_on_color(accent, seed.enforce_wcag)
  let accent_bg = if seed.is_dark {
    mix_ok(surface, accent, (0.18 + c * 0.06).min(0.35))
  } else {
    mix_ok(surface, accent, (0.10 + c * 0.04).min(0.22))
  }
  let accent_bg_hover = if seed.is_dark {
    mix_ok(surface, accent, (0.23 + c * 0.07).min(0.42))
  } else {
    mix_ok(surface, accent, (0.14 + c * 0.05).min(0.28))
  }
  let accent_bg_active = if seed.is_dark {
    mix_ok(surface, accent, (0.28 + c * 0.08).min(0.48))
  } else {
    mix_ok(surface, accent, (0.18 + c * 0.06).min(0.34))
  }
  let button_primary = accent
  let on_button_primary = on_accent
  let button_secondary = elevated_secondary
  let on_button_secondary = ensure_or_keep(
    text_primary,
    button_secondary,
    4.5,
    seed.enforce_wcag,
  )

  // Semantic accents + soft backgrounds + WCAG-guaranteed foregrounds
  let success = seed.success
  let on_success = pick_on_color(success, seed.enforce_wcag)
  let success_soft = mix_ok(
    surface,
    success,
    if seed.is_dark {
      0.22
    } else {
      0.14
    },
  )
  let warning = seed.warning
  let on_warning = pick_on_color(warning, seed.enforce_wcag)
  let warning_soft = mix_ok(
    surface,
    warning,
    if seed.is_dark {
      0.22
    } else {
      0.14
    },
  )
  let danger = seed.danger
  let on_danger = pick_on_color(danger, seed.enforce_wcag)
  let danger_soft = mix_ok(
    surface,
    danger,
    if seed.is_dark {
      0.22
    } else {
      0.14
    },
  )
  let info = seed.info
  let on_info = pick_on_color(info, seed.enforce_wcag)
  let info_soft = mix_ok(surface, info, if seed.is_dark { 0.22 } else { 0.14 })
  let selection = accent.with_alpha(if seed.is_dark { 0.32 } else { 0.24 })

  // Perceptual accessible scales (Stripe contrast-targeted)
  let accent_scale = generate_accessible_scale(
    accent.to_rgba(),
    surface_rgba,
    name="accent",
  )
  let neutral_scale = generate_accessible_scale(
    ink.to_rgba(),
    surface_rgba,
    name="neutral",
  )
  let success_scale = generate_accessible_scale(
    success.to_rgba(),
    surface_rgba,
    name="success",
  )
  let warning_scale = generate_accessible_scale(
    warning.to_rgba(),
    surface_rgba,
    name="warning",
  )
  let danger_scale = generate_accessible_scale(
    danger.to_rgba(),
    surface_rgba,
    name="danger",
  )

  {
    seed,
    surface,
    surface_under,
    panel,
    elevated_primary,
    elevated_secondary,
    control,
    editor,
    text_primary,
    text_secondary,
    text_tertiary,
    text_accent,
    icon_primary,
    icon_secondary,
    icon_tertiary,
    icon_accent,
    border_light,
    border,
    border_heavy,
    border_focus,
    scrim,
    accent,
    on_accent,
    accent_bg,
    accent_bg_hover,
    accent_bg_active,
    button_primary,
    on_button_primary,
    button_secondary,
    on_button_secondary,
    success,
    on_success,
    success_soft,
    warning,
    on_warning,
    warning_soft,
    danger,
    on_danger,
    danger_soft,
    info,
    on_info,
    info_soft,
    selection,
    accent_scale,
    neutral_scale,
    success_scale,
    warning_scale,
    danger_scale,
  }
}

///|
fn make_audit(
  pair : String,
  fg : @Colors.Color,
  bg : @Colors.Color,
  required : Double,
) -> ContrastAuditEntry {
  let fg_rgba = fg.to_rgba()
  let bg_rgba = bg.to_rgba()
  let wcag = wcag_contrast(fg_rgba, bg_rgba)
  let apca = contrast_apca(text=fg_rgba, bg=bg_rgba)
  let level = wcag_level(fg_rgba, bg_rgba)
  { pair, fg, bg, wcag, apca, level, required, passed: wcag >= required, }
}

///|
/// Audit every key semantic foreground/background pair in the generated
/// `SurfaceScheme` for WCAG 2.1 contrast and APCA Lc compliance.
pub fn SurfaceScheme::audit(self : SurfaceScheme) -> Array[ContrastAuditEntry] {
  [
    make_audit("text_primary / surface", self.text_primary, self.surface, 7.0),
    make_audit(
      "text_secondary / surface",
      self.text_secondary,
      self.surface,
      4.5,
    ),
    make_audit("text_tertiary / surface", self.text_tertiary, self.surface, 3.0),
    make_audit("text_accent / surface", self.text_accent, self.surface, 4.5),
    make_audit("text_primary / panel", self.text_primary, self.panel, 4.5),
    make_audit("on_accent / accent", self.on_accent, self.accent, 4.5),
    make_audit(
      "on_button_secondary / button_secondary",
      self.on_button_secondary,
      self.button_secondary,
      4.5,
    ),
    make_audit("on_success / success", self.on_success, self.success, 4.5),
    make_audit("on_warning / warning", self.on_warning, self.warning, 4.5),
    make_audit("on_danger / danger", self.on_danger, self.danger, 4.5),
    make_audit("on_info / info", self.on_info, self.info, 4.5),
    make_audit("border_focus / surface", self.border_focus, self.surface, 3.0),
  ]
}
