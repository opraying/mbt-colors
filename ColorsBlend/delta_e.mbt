///| Perceptual color difference metrics: Delta E OK, Delta E 76, and CIEDE2000.

///|
pub fn delta_e_ok_oklab(a : @Colors.Oklab, b : @Colors.Oklab) -> Double {
  let dl = a.l - b.l
  let da = a.a - b.a
  let db = a.b - b.b
  (dl * dl + da * da + db * db).sqrt()
}

///|
/// Fast perceptual Euclidean distance in OKLab space.
pub fn delta_e_ok(a : @Colors.Rgba, b : @Colors.Rgba) -> Double {
  delta_e_ok_oklab(a.to_oklab(), b.to_oklab())
}

///|
/// Classic CIE76 Delta E in CIE Lab space.
pub fn delta_e_76(a : @Colors.Rgba, b : @Colors.Rgba) -> Double {
  let l1 = a.to_lab()
  let l2 = b.to_lab()
  let dl = l1.l - l2.l
  let da = l1.a - l2.a
  let db = l1.b - l2.b
  (dl * dl + da * da + db * db).sqrt()
}

///|
const POW_25_7 : Double = 6103515625.0

///|
fn pow7(x : Double) -> Double {
  let x2 = x * x
  let x4 = x2 * x2
  x4 * x2 * x
}

///|
/// Industry-standard CIEDE2000 perceptual color difference.
pub fn delta_e_2000(a : @Colors.Rgba, b : @Colors.Rgba) -> Double {
  let l1 = a.to_lab()
  let l2 = b.to_lab()
  let deg2rad = @math.PI / 180.0
  let rad2deg = 180.0 / @math.PI
  let c1 = (l1.a * l1.a + l1.b * l1.b).sqrt()
  let c2 = (l2.a * l2.a + l2.b * l2.b).sqrt()
  let c_bar = (c1 + c2) * 0.5
  let c_bar7 = pow7(c_bar)
  let g = 0.5 * (1.0 - (c_bar7 / (c_bar7 + POW_25_7)).sqrt())
  let a1p = (1.0 + g) * l1.a
  let a2p = (1.0 + g) * l2.a
  let c1p = (a1p * a1p + l1.b * l1.b).sqrt()
  let c2p = (a2p * a2p + l2.b * l2.b).sqrt()
  let hp = fn(bv : Double, ap : Double) -> Double {
    if bv == 0.0 && ap == 0.0 {
      0.0
    } else {
      wrap360(@math.atan2(bv, ap) * rad2deg)
    }
  }
  let h1p = hp(l1.b, a1p)
  let h2p = hp(l2.b, a2p)
  let dlp = l2.l - l1.l
  let dcp = c2p - c1p
  let dhp_deg = if c1p * c2p == 0.0 {
    0.0
  } else {
    let diff = h2p - h1p
    if diff.abs() <= 180.0 {
      diff
    } else if diff > 180.0 {
      diff - 360.0
    } else {
      diff + 360.0
    }
  }
  let dhp = 2.0 * (c1p * c2p).sqrt() * @math.sin(dhp_deg * 0.5 * deg2rad)
  let lp_bar = (l1.l + l2.l) * 0.5
  let cp_bar = (c1p + c2p) * 0.5
  let hp_bar = if c1p * c2p == 0.0 {
    h1p + h2p
  } else if (h1p - h2p).abs() <= 180.0 {
    (h1p + h2p) * 0.5
  } else if h1p + h2p < 360.0 {
    (h1p + h2p + 360.0) * 0.5
  } else {
    (h1p + h2p - 360.0) * 0.5
  }
  let t = 1.0 -
    0.17 * @math.cos((hp_bar - 30.0) * deg2rad) +
    0.24 * @math.cos(2.0 * hp_bar * deg2rad) +
    0.32 * @math.cos((3.0 * hp_bar + 6.0) * deg2rad) -
    0.20 * @math.cos((4.0 * hp_bar - 63.0) * deg2rad)
  let dt_norm = (hp_bar - 275.0) / 25.0
  let dtheta = 30.0 * @math.exp(-(dt_norm * dt_norm))
  let cp_bar7 = pow7(cp_bar)
  let rc = 2.0 * (cp_bar7 / (cp_bar7 + POW_25_7)).sqrt()
  let lp50 = (lp_bar - 50.0) * (lp_bar - 50.0)
  let sl = 1.0 + 0.015 * lp50 / (20.0 + lp50).sqrt()
  let sc = 1.0 + 0.045 * cp_bar
  let sh = 1.0 + 0.015 * cp_bar * t
  let rt = -@math.sin(2.0 * dtheta * deg2rad) * rc
  let tl = dlp / sl
  let tc = dcp / sc
  let th = dhp / sh
  (tl * tl + tc * tc + th * th + rt * tc * th).sqrt()
}
