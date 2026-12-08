///| Pure-MoonBit CSS Color 4 parser:
/// `#rgb`, `#rgba`, `#rrggbb`, `#rrggbbaa`, `rgb(...)`, `rgba(...)`,
/// `hsl(...)`, `hsla(...)`, `oklch(...)`, `oklab(...)`, `lab(...)`,
/// `lch(...)`, `hwb(...)`, `color-mix(...)`, and all 148 standard CSS named colors.

///|
fn hex_nibble(code : Int32) -> Int32? {
  if code >= 48 && code <= 57 {
    Some(code - 48)
  } else if code >= 97 && code <= 102 {
    Some(code - 97 + 10)
  } else if code >= 65 && code <= 70 {
    Some(code - 65 + 10)
  } else {
    None
  }
}

///|
fn hex_byte(s : String, i : Int32) -> Int32? {
  match (hex_nibble(s[i].to_int()), hex_nibble(s[i + 1].to_int())) {
    (Some(hi), Some(lo)) => Some((hi << 4) | lo)
    _ => None
  }
}

///|
fn is_hex_digits(s : String) -> Bool {
  if s.length() == 0 {
    return false
  }
  for c in s {
    if hex_nibble(c.to_int()) is None {
      return false
    }
  }
  true
}

///|
fn parse_hex_u32(raw : String) -> UInt32? {
  let digits = match raw.strip_prefix("#") {
    Some(rest) => rest.to_owned()
    None => raw
  }
  if !is_hex_digits(digits) {
    return None
  }
  match digits.length() {
    3 =>
      match
        (
          hex_nibble(digits[0].to_int()),
          hex_nibble(digits[1].to_int()),
          hex_nibble(digits[2].to_int()),
        ) {
        (Some(r), Some(g), Some(b)) =>
          Some(rgba_u32((r << 4) | r, (g << 4) | g, (b << 4) | b))
        _ => None
      }
    4 =>
      match
        (
          hex_nibble(digits[0].to_int()),
          hex_nibble(digits[1].to_int()),
          hex_nibble(digits[2].to_int()),
          hex_nibble(digits[3].to_int()),
        ) {
        (Some(r), Some(g), Some(b), Some(a)) =>
          Some(
            rgba_u32((r << 4) | r, (g << 4) | g, (b << 4) | b, a=(a << 4) | a),
          )
        _ => None
      }
    6 =>
      match (hex_byte(digits, 0), hex_byte(digits, 2), hex_byte(digits, 4)) {
        (Some(r), Some(g), Some(b)) => Some(rgba_u32(r, g, b))
        _ => None
      }
    8 =>
      match
        (
          hex_byte(digits, 0),
          hex_byte(digits, 2),
          hex_byte(digits, 4),
          hex_byte(digits, 6),
        ) {
        (Some(r), Some(g), Some(b), Some(a)) => Some(rgba_u32(r, g, b, a~))
        _ => None
      }
    _ => None
  }
}

///|
fn parse_double_opt_c(s : String) -> Double? {
  let t = s.trim().to_owned()
  if t.length() == 0 {
    return None
  }
  Some(@string.parse_double(t)) catch {
    _ => None
  }
}

///|
fn split_color_args(inner : String) -> Array[String] {
  let out : Array[String] = []
  let cur = StringBuilder()
  for c in inner {
    if c == ',' || c == '/' || c == ' ' || c == '\t' {
      let part = cur.to_string()
      if part.length() > 0 {
        out.push(part)
        cur.reset()
      }
    } else {
      cur.write_char(c)
    }
  }
  let tail = cur.to_string()
  if tail.length() > 0 {
    out.push(tail)
  }
  out
}

///|
fn parse_alpha_channel(tok : String) -> Int32? {
  match tok.strip_suffix("%") {
    Some(p) =>
      parse_double_opt_c(p.to_owned()).map(fn(v) {
        (v.clamp(min=0.0, max=100.0) / 100.0 * 255.0).round().to_int()
      })
    None =>
      parse_double_opt_c(tok).map(fn(v) {
        (v.clamp(min=0.0, max=1.0) * 255.0).round().to_int()
      })
  }
}

///|
fn parse_rgb_channel(tok : String) -> Int32? {
  match tok.strip_suffix("%") {
    Some(p) =>
      parse_double_opt_c(p.to_owned()).map(fn(v) {
        (v.clamp(min=0.0, max=100.0) / 100.0 * 255.0).round().to_int()
      })
    None =>
      parse_double_opt_c(tok).map(fn(v) {
        v.round().to_int().clamp(min=0, max=255)
      })
  }
}

///|
fn parse_rgb_fn(lower : String) -> UInt32? {
  let inner = match lower.strip_prefix("rgba(") {
    Some(r) =>
      match r.strip_suffix(")") {
        Some(i) => i.to_owned()
        None => return None
      }
    None =>
      match lower.strip_prefix("rgb(") {
        Some(r) =>
          match r.strip_suffix(")") {
            Some(i) => i.to_owned()
            None => return None
          }
        None => return None
      }
  }
  let args = split_color_args(inner)
  if args.length() != 3 && args.length() != 4 {
    return None
  }
  match
    (
      parse_rgb_channel(args[0]),
      parse_rgb_channel(args[1]),
      parse_rgb_channel(args[2]),
    ) {
    (Some(r), Some(g), Some(b)) =>
      if args.length() == 4 {
        parse_alpha_channel(args[3]).map(fn(a) { rgba_u32(r, g, b, a~) })
      } else {
        Some(rgba_u32(r, g, b))
      }
    _ => None
  }
}

///|
fn hue_to_rgb(p : Double, q : Double, t_in : Double) -> Double {
  let mut t = t_in
  if t < 0.0 {
    t = t + 1.0
  }
  if t > 1.0 {
    t = t - 1.0
  }
  if t < 1.0 / 6.0 {
    p + (q - p) * 6.0 * t
  } else if t < 0.5 {
    q
  } else if t < 2.0 / 3.0 {
    p + (q - p) * (2.0 / 3.0 - t) * 6.0
  } else {
    p
  }
}

///|
fn parse_hsl_fn(lower : String) -> UInt32? {
  let inner = match lower.strip_prefix("hsla(") {
    Some(r) =>
      match r.strip_suffix(")") {
        Some(i) => i.to_owned()
        None => return None
      }
    None =>
      match lower.strip_prefix("hsl(") {
        Some(r) =>
          match r.strip_suffix(")") {
            Some(i) => i.to_owned()
            None => return None
          }
        None => return None
      }
  }
  let args = split_color_args(inner)
  if args.length() != 3 && args.length() != 4 {
    return None
  }
  let h_str = match args[0].strip_suffix("deg") {
    Some(x) => x.to_owned()
    None => args[0]
  }
  let s_str = match args[1].strip_suffix("%") {
    Some(x) => x.to_owned()
    None => args[1]
  }
  let l_str = match args[2].strip_suffix("%") {
    Some(x) => x.to_owned()
    None => args[2]
  }
  match
    (
      parse_double_opt_c(h_str),
      parse_double_opt_c(s_str),
      parse_double_opt_c(l_str),
    ) {
    (Some(h_deg), Some(s_pct), Some(l_pct)) => {
      let mut h = h_deg % 360.0 / 360.0
      if h < 0.0 {
        h = h + 1.0
      }
      let s = (s_pct / 100.0).clamp(min=0.0, max=1.0)
      let l = (l_pct / 100.0).clamp(min=0.0, max=1.0)
      let (rf, gf, bf) = if s == 0.0 {
        (l, l, l)
      } else {
        let q = if l < 0.5 { l * (1.0 + s) } else { l + s - l * s }
        let p = 2.0 * l - q
        (
          hue_to_rgb(p, q, h + 1.0 / 3.0),
          hue_to_rgb(p, q, h),
          hue_to_rgb(p, q, h - 1.0 / 3.0),
        )
      }
      let r = (rf * 255.0).round().to_int().clamp(min=0, max=255)
      let g = (gf * 255.0).round().to_int().clamp(min=0, max=255)
      let b = (bf * 255.0).round().to_int().clamp(min=0, max=255)
      if args.length() == 4 {
        parse_alpha_channel(args[3]).map(fn(a) { rgba_u32(r, g, b, a~) })
      } else {
        Some(rgba_u32(r, g, b))
      }
    }
    _ => None
  }
}

///|
fn parse_angle_rad(s : String) -> Double? {
  let t = s.trim().to_owned()
  if t == "none" {
    return Some(0.0)
  }
  match t.strip_suffix("deg") {
    Some(n) =>
      return parse_double_opt_c(n.to_owned()).map(fn(d) {
        d * 3.141592653589793 / 180.0
      })
    None => ()
  }
  match t.strip_suffix("rad") {
    Some(n) => return parse_double_opt_c(n.to_owned())
    None => ()
  }
  match t.strip_suffix("turn") {
    Some(n) =>
      return parse_double_opt_c(n.to_owned()).map(fn(v) {
        v * 6.283185307179586
      })
    None => ()
  }
  match t.strip_suffix("grad") {
    Some(n) =>
      return parse_double_opt_c(n.to_owned()).map(fn(g) {
        g * 3.141592653589793 / 200.0
      })
    None => ()
  }
  parse_double_opt_c(t).map(fn(d) { d * 3.141592653589793 / 180.0 })
}

///|
fn parse_unit_or_pct(s : String, pct_scale : Double) -> Double? {
  let t = s.trim().to_owned()
  if t == "none" {
    return Some(0.0)
  }
  match t.strip_suffix("%") {
    Some(p) =>
      parse_double_opt_c(p.to_owned()).map(fn(v) { v / 100.0 * pct_scale })
    None => parse_double_opt_c(t)
  }
}

///|
#inline(never)
fn parse_color_fn_parts(
  s : String,
  prefix : String,
) -> (String, String, String, Int32)? {
  let inner = match s.strip_prefix(prefix) {
    Some(r) =>
      match r.strip_suffix(")") {
        Some(x) => x.to_owned()
        None => return None
      }
    None => return None
  }
  let parts = split_color_args(inner)
  if parts.length() != 3 && parts.length() != 4 {
    return None
  }
  let alpha = if parts.length() == 4 {
    match parse_alpha_channel(parts[3]) {
      Some(v) => v
      None => return None
    }
  } else {
    255
  }
  Some((parts[0], parts[1], parts[2], alpha))
}

///|
fn oklab_to_u32(l : Double, a : Double, b : Double, alpha : Int32) -> UInt32 {
  let rgba = oklab_to_rgba({ l, a, b, alpha: alpha.to_double() / 255.0, })
  let r = (clamp01(rgba.r) * 255.0).round().to_int()
  let g = (clamp01(rgba.g) * 255.0).round().to_int()
  let bl = (clamp01(rgba.b) * 255.0).round().to_int()
  rgba_u32(r, g, bl, a=alpha)
}

///|
fn parse_oklch_fn(s : String) -> UInt32? {
  let (p0, p1, p2, alpha) = match parse_color_fn_parts(s, "oklch(") {
    Some(t) => t
    None => return None
  }
  let l = match parse_unit_or_pct(p0, 1.0) {
    Some(v) => v
    None => return None
  }
  let c = match parse_unit_or_pct(p1, 0.4) {
    Some(v) => v
    None => return None
  }
  let h_rad = match parse_angle_rad(p2) {
    Some(v) => v
    None => return None
  }
  Some(oklab_to_u32(l, c * @math.cos(h_rad), c * @math.sin(h_rad), alpha))
}

///|
fn parse_oklab_fn(s : String) -> UInt32? {
  let (p0, p1, p2, alpha) = match parse_color_fn_parts(s, "oklab(") {
    Some(t) => t
    None => return None
  }
  let l = match parse_unit_or_pct(p0, 1.0) {
    Some(v) => v
    None => return None
  }
  let a = match parse_unit_or_pct(p1, 0.4) {
    Some(v) => v
    None => return None
  }
  let b = match parse_unit_or_pct(p2, 0.4) {
    Some(v) => v
    None => return None
  }
  Some(oklab_to_u32(l, a, b, alpha))
}

///|
fn cielab_to_u32(l : Double, a : Double, b : Double, alpha : Int32) -> UInt32 {
  let fy = (l + 16.0) / 116.0
  let fx = a / 500.0 + fy
  let fz = fy - b / 200.0
  let eps = 216.0 / 24389.0
  let kappa = 24389.0 / 27.0
  let xr = if fx * fx * fx > eps {
    fx * fx * fx
  } else {
    (116.0 * fx - 16.0) / kappa
  }
  let yr = if l > kappa * eps {
    let t = (l + 16.0) / 116.0
    t * t * t
  } else {
    l / kappa
  }
  let zr = if fz * fz * fz > eps {
    fz * fz * fz
  } else {
    (116.0 * fz - 16.0) / kappa
  }
  // D50 white point
  let x50 = xr * 0.96422
  let y50 = yr * 1.0
  let z50 = zr * 0.82521
  // Bradford D50 -> D65
  let x65 = 0.9555766 * x50 - 0.0230393 * y50 + 0.0631636 * z50
  let y65 = -0.0282895 * x50 + 1.0099416 * y50 + 0.0210077 * z50
  let z65 = 0.0122982 * x50 - 0.0204830 * y50 + 1.3299098 * z50
  // XYZ D65 -> linear sRGB
  let r_lin = 3.2404542 * x65 - 1.5371385 * y65 - 0.4985314 * z65
  let g_lin = -0.9692660 * x65 + 1.8760108 * y65 + 0.0415560 * z65
  let b_lin = 0.0556434 * x65 - 0.2040259 * y65 + 1.0572252 * z65
  let r = (linear_to_srgb(clamp01(r_lin)) * 255.0).round().to_int()
  let g = (linear_to_srgb(clamp01(g_lin)) * 255.0).round().to_int()
  let bl = (linear_to_srgb(clamp01(b_lin)) * 255.0).round().to_int()
  rgba_u32(r, g, bl, a=alpha)
}

///|
fn parse_lab_fn(s : String) -> UInt32? {
  let (p0, p1, p2, alpha) = match parse_color_fn_parts(s, "lab(") {
    Some(t) => t
    None => return None
  }
  let l = match parse_unit_or_pct(p0, 100.0) {
    Some(v) => v
    None => return None
  }
  let a = match parse_unit_or_pct(p1, 125.0) {
    Some(v) => v
    None => return None
  }
  let b = match parse_unit_or_pct(p2, 125.0) {
    Some(v) => v
    None => return None
  }
  Some(cielab_to_u32(l, a, b, alpha))
}

///|
fn parse_lch_fn(s : String) -> UInt32? {
  let (p0, p1, p2, alpha) = match parse_color_fn_parts(s, "lch(") {
    Some(t) => t
    None => return None
  }
  let l = match parse_unit_or_pct(p0, 100.0) {
    Some(v) => v
    None => return None
  }
  let c = match parse_unit_or_pct(p1, 150.0) {
    Some(v) => v
    None => return None
  }
  let h_rad = match parse_angle_rad(p2) {
    Some(v) => v
    None => return None
  }
  Some(cielab_to_u32(l, c * @math.cos(h_rad), c * @math.sin(h_rad), alpha))
}

///|
fn parse_hwb_fn(s : String) -> UInt32? {
  let (p0, p1, p2, alpha) = match parse_color_fn_parts(s, "hwb(") {
    Some(t) => t
    None => return None
  }
  let h_rad = match parse_angle_rad(p0) {
    Some(v) => v
    None => return None
  }
  let h_deg = (h_rad * 180.0 / 3.141592653589793 % 360.0 + 360.0) % 360.0
  let w = match parse_unit_or_pct(p1, 1.0) {
    Some(v) => clamp01(v)
    None => return None
  }
  let bl = match parse_unit_or_pct(p2, 1.0) {
    Some(v) => clamp01(v)
    None => return None
  }
  if w + bl >= 1.0 {
    let gray = (w / (w + bl) * 255.0).round().to_int()
    return Some(rgba_u32(gray, gray, gray, a=alpha))
  }
  let h = h_deg / 360.0
  let r0 = hue_to_rgb(0.0, 1.0, h + 1.0 / 3.0)
  let g0 = hue_to_rgb(0.0, 1.0, h)
  let b0 = hue_to_rgb(0.0, 1.0, h - 1.0 / 3.0)
  let scale = 1.0 - w - bl
  let r = ((r0 * scale + w) * 255.0).round().to_int()
  let g = ((g0 * scale + w) * 255.0).round().to_int()
  let b = ((b0 * scale + w) * 255.0).round().to_int()
  Some(rgba_u32(r, g, b, a=alpha))
}

///|
fn split_top_level_commas(s : String) -> Array[String] {
  let out : Array[String] = []
  let buf = StringBuilder()
  let mut depth = 0
  for ch in s {
    if ch == '(' {
      depth = depth + 1
      buf.write_char(ch)
    } else if ch == ')' {
      if depth > 0 {
        depth = depth - 1
      }
      buf.write_char(ch)
    } else if ch == ',' && depth == 0 {
      out.push(buf.to_string().trim().to_owned())
      buf.reset()
    } else {
      buf.write_char(ch)
    }
  }
  let last = buf.to_string().trim().to_owned()
  if last.length() > 0 {
    out.push(last)
  }
  out
}

///|
fn parse_mix_item(s : String) -> (UInt32, Double?)? {
  let t = s.trim().to_owned()
  let mut depth = 0
  let mut last_ws = -1
  let chars = t.to_array()
  for i = 0; i < chars.length(); i = i + 1 {
    let ch = chars[i]
    if ch == '(' {
      depth = depth + 1
    } else if ch == ')' && depth > 0 {
      depth = depth - 1
    } else if (ch == ' ' || ch == '\t') && depth == 0 {
      last_ws = i
    }
  }
  if last_ws > 0 {
    let left = t.clamped_view(end=last_ws).to_owned().trim().to_owned()
    let right = t.clamped_view(start=last_ws + 1).to_owned().trim().to_owned()
    match right.strip_suffix("%") {
      Some(p) =>
        match (parse_css_color(left), parse_double_opt_c(p.to_owned())) {
          (Some(c), Some(pct)) => return Some((c, Some(clamp01(pct / 100.0))))
          _ => ()
        }
      None => ()
    }
  }
  parse_css_color(t).map(fn(c) { (c, None) })
}

///|
fn parse_color_mix_fn(s : String) -> UInt32? {
  let inner = match s.strip_prefix("color-mix(") {
    Some(r) =>
      match r.strip_suffix(")") {
        Some(x) => x.to_owned()
        None => return None
      }
    None => return None
  }
  let args = split_top_level_commas(inner)
  if args.length() != 3 || !args[0].has_prefix("in ") {
    return None
  }
  let (c1, p1_opt) = match parse_mix_item(args[1]) {
    Some(v) => v
    None => return None
  }
  let (c2, p2_opt) = match parse_mix_item(args[2]) {
    Some(v) => v
    None => return None
  }
  let (w1, w2, alpha_mult) = match (p1_opt, p2_opt) {
    (None, None) => (0.5, 0.5, 1.0)
    (Some(p1), None) => (p1, 1.0 - p1, 1.0)
    (None, Some(p2)) => (1.0 - p2, p2, 1.0)
    (Some(p1), Some(p2)) => {
      let sum = p1 + p2
      if sum <= 0.0 {
        return None
      } else if sum < 1.0 {
        (p1 / sum, p2 / sum, sum)
      } else {
        (p1 / sum, p2 / sum, 1.0)
      }
    }
  }
  if args[0].contains("oklab") || args[0].contains("oklch") {
    let o1 = rgba_to_oklab(Rgba::from_packed(c1))
    let o2 = rgba_to_oklab(Rgba::from_packed(c2))
    let al = o1.alpha * w1 + o2.alpha * w2
    if al <= 0.0001 {
      return Some(0x00000000U)
    }
    let l = (o1.l * o1.alpha * w1 + o2.l * o2.alpha * w2) / al
    let a = (o1.a * o1.alpha * w1 + o2.a * o2.alpha * w2) / al
    let b = (o1.b * o1.alpha * w1 + o2.b * o2.alpha * w2) / al
    return Some(
      oklab_to_u32(l, a, b, (clamp01(al * alpha_mult) * 255.0).round().to_int()),
    )
  }
  let r1 = ((c1 >> 24) & 0xFFU).reinterpret_as_int().to_double()
  let g1 = ((c1 >> 16) & 0xFFU).reinterpret_as_int().to_double()
  let b1 = ((c1 >> 8) & 0xFFU).reinterpret_as_int().to_double()
  let al1 = (c1 & 0xFFU).reinterpret_as_int().to_double() / 255.0
  let r2 = ((c2 >> 24) & 0xFFU).reinterpret_as_int().to_double()
  let g2 = ((c2 >> 16) & 0xFFU).reinterpret_as_int().to_double()
  let b2 = ((c2 >> 8) & 0xFFU).reinterpret_as_int().to_double()
  let al2 = (c2 & 0xFFU).reinterpret_as_int().to_double() / 255.0
  let al = al1 * w1 + al2 * w2
  if al <= 0.0001 {
    return Some(0x00000000U)
  }
  let r = ((r1 * al1 * w1 + r2 * al2 * w2) / al).round().to_int()
  let g = ((g1 * al1 * w1 + g2 * al2 * w2) / al).round().to_int()
  let b = ((b1 * al1 * w1 + b2 * al2 * w2) / al).round().to_int()
  Some(rgba_u32(r, g, b, a=(clamp01(al * alpha_mult) * 255.0).round().to_int()))
}

///|
let named_css_colors : ReadOnlyArray[(String, UInt32)] = [
  ("aliceblue", 0xF0F8FFFFU),
  ("antiquewhite", 0xFAEBD7FFU),
  ("aqua", 0x00FFFFFFU),
  ("aquamarine", 0x7FFFD4FFU),
  ("azure", 0xF0FFFFFFU),
  ("beige", 0xF5F5DCFFU),
  ("bisque", 0xFFE4C4FFU),
  ("black", 0x000000FFU),
  ("blanchedalmond", 0xFFEBCDFFU),
  ("blue", 0x0000FFFFU),
  ("blueviolet", 0x8A2BE2FFU),
  ("brown", 0xA52A2AFFU),
  ("burlywood", 0xDEB887FFU),
  ("cadetblue", 0x5F9EA0FFU),
  ("chartreuse", 0x7FFF00FFU),
  ("chocolate", 0xD2691EFFU),
  ("coral", 0xFF7F50FFU),
  ("cornflowerblue", 0x6495EDFFU),
  ("cornsilk", 0xFFF8DCFFU),
  ("crimson", 0xDC143CFFU),
  ("cyan", 0x00FFFFFFU),
  ("darkblue", 0x00008BFFU),
  ("darkcyan", 0x008B8BFFU),
  ("darkgoldenrod", 0xB8860BFFU),
  ("darkgray", 0xA9A9A9FFU),
  ("darkgreen", 0x006400FFU),
  ("darkgrey", 0xA9A9A9FFU),
  ("darkkhaki", 0xBDB76BFFU),
  ("darkmagenta", 0x8B008BFFU),
  ("darkolivegreen", 0x556B2FFFU),
  ("darkorange", 0xFF8C00FFU),
  ("darkorchid", 0x9932CCFFU),
  ("darkred", 0x8B0000FFU),
  ("darksalmon", 0xE9967AFFU),
  ("darkseagreen", 0x8FBC8FFFU),
  ("darkslateblue", 0x483D8BFFU),
  ("darkslategray", 0x2F4F4FFFU),
  ("darkslategrey", 0x2F4F4FFFU),
  ("darkturquoise", 0x00CED1FFU),
  ("darkviolet", 0x9400D3FFU),
  ("deeppink", 0xFF1493FFU),
  ("deepskyblue", 0x00BFFFFFU),
  ("dimgray", 0x696969FFU),
  ("dimgrey", 0x696969FFU),
  ("dodgerblue", 0x1E90FFFFU),
  ("firebrick", 0xB22222FFU),
  ("floralwhite", 0xFFFAF0FFU),
  ("forestgreen", 0x228B22FFU),
  ("fuchsia", 0xFF00FFFFU),
  ("gainsboro", 0xDCDCDCFFU),
  ("ghostwhite", 0xF8F8FFFFU),
  ("gold", 0xFFD700FFU),
  ("goldenrod", 0xDAA520FFU),
  ("gray", 0x808080FFU),
  ("green", 0x008000FFU),
  ("greenyellow", 0xADFF2FFFU),
  ("grey", 0x808080FFU),
  ("honeydew", 0xF0FFF0FFU),
  ("hotpink", 0xFF69B4FFU),
  ("indianred", 0xCD5C5CFFU),
  ("indigo", 0x4B0082FFU),
  ("ivory", 0xFFFFF0FFU),
  ("khaki", 0xF0E68CFFU),
  ("lavender", 0xE6E6FAFFU),
  ("lavenderblush", 0xFFF0F5FFU),
  ("lawngreen", 0x7CFC00FFU),
  ("lemonchiffon", 0xFFFACDFFU),
  ("lightblue", 0xADD8E6FFU),
  ("lightcoral", 0xF08080FFU),
  ("lightcyan", 0xE0FFFFFFU),
  ("lightgoldenrodyellow", 0xFAFAD2FFU),
  ("lightgray", 0xD3D3D3FFU),
  ("lightgreen", 0x90EE90FFU),
  ("lightgrey", 0xD3D3D3FFU),
  ("lightpink", 0xFFB6C1FFU),
  ("lightsalmon", 0xFFA07AFFU),
  ("lightseagreen", 0x20B2AAFFU),
  ("lightskyblue", 0x87CEFAFFU),
  ("lightslategray", 0x778899FFU),
  ("lightslategrey", 0x778899FFU),
  ("lightsteelblue", 0xB0C4DEFFU),
  ("lightyellow", 0xFFFFE0FFU),
  ("lime", 0x00FF00FFU),
  ("limegreen", 0x32CD32FFU),
  ("linen", 0xFAF0E6FFU),
  ("magenta", 0xFF00FFFFU),
  ("maroon", 0x800000FFU),
  ("mediumaquamarine", 0x66CDAAFFU),
  ("mediumblue", 0x0000CDFFU),
  ("mediumorchid", 0xBA55D3FFU),
  ("mediumpurple", 0x9370DBFFU),
  ("mediumseagreen", 0x3CB371FFU),
  ("mediumslateblue", 0x7B68EEFFU),
  ("mediumspringgreen", 0x00FA9AFFU),
  ("mediumturquoise", 0x48D1CCFFU),
  ("mediumvioletred", 0xC71585FFU),
  ("midnightblue", 0x191970FFU),
  ("mintcream", 0xF5FFFAFFU),
  ("mistyrose", 0xFFE4E1FFU),
  ("moccasin", 0xFFE4B5FFU),
  ("navajowhite", 0xFFDEADFFU),
  ("navy", 0x000080FFU),
  ("oldlace", 0xFDF5E6FFU),
  ("olive", 0x808000FFU),
  ("olivedrab", 0x6B8E23FFU),
  ("orange", 0xFFA500FFU),
  ("orangered", 0xFF4500FFU),
  ("orchid", 0xDA70D6FFU),
  ("palegoldenrod", 0xEEE8AAFFU),
  ("palegreen", 0x98FB98FFU),
  ("paleturquoise", 0xAFEEEEFFU),
  ("palevioletred", 0xDB7093FFU),
  ("papayawhip", 0xFFEFD5FFU),
  ("peachpuff", 0xFFDAB9FFU),
  ("peru", 0xCD853FFFU),
  ("pink", 0xFFC0CBFFU),
  ("plum", 0xDDA0DDFFU),
  ("powderblue", 0xB0E0E6FFU),
  ("purple", 0x800080FFU),
  ("rebeccapurple", 0x663399FFU),
  ("red", 0xFF0000FFU),
  ("rosybrown", 0xBC8F8FFFU),
  ("royalblue", 0x4169E1FFU),
  ("saddlebrown", 0x8B4513FFU),
  ("salmon", 0xFA8072FFU),
  ("sandybrown", 0xF4A460FFU),
  ("seagreen", 0x2E8B57FFU),
  ("seashell", 0xFFF5EEFFU),
  ("sienna", 0xA0522DFFU),
  ("silver", 0xC0C0C0FFU),
  ("skyblue", 0x87CEEBFFU),
  ("slateblue", 0x6A5ACDFFU),
  ("slategray", 0x708090FFU),
  ("slategrey", 0x708090FFU),
  ("snow", 0xFFFAFAFFU),
  ("springgreen", 0x00FF7FFFU),
  ("steelblue", 0x4682B4FFU),
  ("tan", 0xD2B48CFFU),
  ("teal", 0x008080FFU),
  ("thistle", 0xD8BFD8FFU),
  ("tomato", 0xFF6347FFU),
  ("transparent", 0x00000000U),
  ("turquoise", 0x40E0D0FFU),
  ("violet", 0xEE82EEFFU),
  ("wheat", 0xF5DEB3FFU),
  ("white", 0xFFFFFFFFU),
  ("whitesmoke", 0xF5F5F5FFU),
  ("yellow", 0xFFFF00FFU),
  ("yellowgreen", 0x9ACD32FFU),
]

///|
fn str_cmp_lex(a : String, b : String) -> Int32 {
  let la = a.length()
  let lb = b.length()
  let n = if la < lb { la } else { lb }
  for i in 0..<n {
    let ca = a.unsafe_get(i)
    let cb = b.unsafe_get(i)
    if ca != cb {
      return if ca < cb { -1 } else { 1 }
    }
  }
  if la < lb {
    -1
  } else if la > lb {
    1
  } else {
    0
  }
}

///|
fn parse_named_css_color(lower : String) -> UInt32? {
  let mut lo = 0
  let mut hi = named_css_colors.length() - 1
  while lo <= hi {
    let mid = lo + (hi - lo) / 2
    let entry = named_css_colors[mid]
    let c = str_cmp_lex(lower, entry.0)
    if c == 0 {
      return Some(entry.1)
    } else if c < 0 {
      hi = mid - 1
    } else {
      lo = mid + 1
    }
  }
  None
}

///|
fn parse_color_space_fn(s : String) -> WideColor? {
  let inner = match s.strip_prefix("color(") {
    Some(r) =>
      match r.strip_suffix(")") {
        Some(x) => x.to_owned()
        None => return None
      }
    None => return None
  }
  let parts = split_color_args(inner)
  if parts.length() != 4 && parts.length() != 5 {
    return None
  }
  let space : ColorSpace = match parts[0] {
    "srgb" => Srgb
    "srgb-linear" => LinearSrgb
    "display-p3" => DisplayP3
    "display-p3-linear" => LinearDisplayP3
    "a98-rgb" => A98Rgb
    "prophoto-rgb" => ProPhotoRgb
    "rec2020" => Rec2020
    "xyz" | "xyz-d65" => XyzD65
    "xyz-d50" => XyzD50
    _ => return None
  }
  let c0 = match parse_unit_or_pct(parts[1], 1.0) {
    Some(v) => v
    None => return None
  }
  let c1 = match parse_unit_or_pct(parts[2], 1.0) {
    Some(v) => v
    None => return None
  }
  let c2 = match parse_unit_or_pct(parts[3], 1.0) {
    Some(v) => v
    None => return None
  }
  let alpha = if parts.length() == 5 {
    match parse_alpha_channel(parts[4]) {
      Some(v) => v.to_double() / 255.0
      None => return None
    }
  } else {
    1.0
  }
  Some(WideColor::new(space, c0, c1, c2, alpha~))
}

///|
/// Parse a CSS Color 4 `color(<space> c0 c1 c2 [/ alpha])` string or any standard CSS color
/// into a `WideColor` (preserving wide-gamut coordinates for `color(...)`).
pub fn WideColor::parse(s : StringView) -> WideColor? {
  let t = s.to_owned().trim().to_owned()
  let lower = t.to_lower()
  if lower.has_prefix("color(") {
    return parse_color_space_fn(lower)
  }
  parse_css_color(s).map(fn(u) { WideColor::from_color(Color::from_packed(u)) })
}

///|
/// Parse a CSS Color 4 string (`#rgb`, `#rgba`, `#rrggbb`, `#rrggbbaa`,
/// `rgb(...)`, `rgba(...)`, `hsl(...)`, `hsla(...)`, `oklch(...)`, `oklab(...)`,
/// `lab(...)`, `lch(...)`, `hwb(...)`, `color(...)`, `color-mix(...)`, and CSS named colors)
/// into packed `0xRRGGBBAA`.
pub fn parse_css_color(s : StringView) -> UInt32? {
  let t = s.to_owned().trim().to_owned()
  if t.length() == 0 {
    return None
  }
  if t.has_prefix("#") {
    return parse_hex_u32(t)
  }
  let lower = t.to_lower()
  match parse_named_css_color(lower) {
    Some(c) => return Some(c)
    None => ()
  }
  if lower.has_prefix("rgba(") || lower.has_prefix("rgb(") {
    return parse_rgb_fn(lower)
  }
  if lower.has_prefix("hsla(") || lower.has_prefix("hsl(") {
    return parse_hsl_fn(lower)
  }
  if lower.has_prefix("oklch(") {
    return parse_oklch_fn(lower)
  }
  if lower.has_prefix("oklab(") {
    return parse_oklab_fn(lower)
  }
  if lower.has_prefix("lab(") {
    return parse_lab_fn(lower)
  }
  if lower.has_prefix("lch(") {
    return parse_lch_fn(lower)
  }
  if lower.has_prefix("hwb(") {
    return parse_hwb_fn(lower)
  }
  if lower.has_prefix("color(") {
    return parse_color_space_fn(lower).map(fn(w) { w.to_color_clipped().packed })
  }
  if lower.has_prefix("color-mix(") {
    return parse_color_mix_fn(lower)
  }
  if is_hex_digits(t) {
    return parse_hex_u32(t)
  }
  None
}
