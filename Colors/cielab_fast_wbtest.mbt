///|
test "cielab_to_u32 fast path matches slow path across Lab sweep" {
  let alphas : Array[Int32] = [255, 128]
  for alpha in alphas {
    for li in 0..<=40 {
      let l = li.to_double() * 2.5
      for ai in -25..<=25 {
        let a = ai.to_double() * 5.0
        for bi in -25..<=25 {
          let b = bi.to_double() * 5.0
          assert_eq(
            cielab_to_u32(l, a, b, alpha),
            cielab_to_u32_slow(l, a, b, alpha),
          )
        }
      }
    }
  }
  // Gamut edges and near-boundary points
  let edges : Array[(Double, Double, Double, Int32)] = [
    (0.0, 0.0, 0.0, 255),
    (100.0, 0.0, 0.0, 255),
    (53.23288, 80.1093, 67.22006, 255),
    (87.73703, -86.1846, 83.18116, 255),
    (32.30258, 79.19666, -107.86368, 255),
    (50.0, 120.0, -120.0, 200),
    (0.5, 0.0, 0.0, 255),
    (99.9, 0.1, -0.1, 255),
  ]
  for pt in edges {
    let (l, a, b, alpha) = pt
    assert_eq(cielab_to_u32(l, a, b, alpha), cielab_to_u32_slow(l, a, b, alpha))
  }
}
