///|
test "solve_for_contrast hits WCAG targets across wildly different hues (yellow vs blue)" {
  let white = @Colors.Color::rgb(r=255, g=255, b=255).to_rgba()
  let yellow = @Colors.Color::rgb(r=250, g=204, b=21).to_rgba()
  let indigo = @Colors.Color::rgb(r=99, g=91, b=255).to_rgba()
  let emerald = @Colors.Color::rgb(r=16, g=185, b=129).to_rgba()

  for seed in [yellow, indigo, emerald] {
    let aa = @ColorsDesign.solve_for_contrast(seed, white, 4.5)
    let aaa = @ColorsDesign.solve_for_contrast(seed, white, 7.0)
    assert_true(@ColorsDesign.wcag_contrast(aa, white) >= 4.45)
    assert_true(@ColorsDesign.wcag_contrast(aaa, white) >= 6.95)
  }
}

///|
test "generate_accessible_scale produces uniform perceptual lightness across hues" {
  let white = @Colors.Color::rgb(r=255, g=255, b=255).to_rgba()
  let yellow_scale = @ColorsDesign.generate_accessible_scale(
    @Colors.Color::rgb(r=234, g=179, b=8).to_rgba(),
    white,
    name="yellow",
  )
  let blue_scale = @ColorsDesign.generate_accessible_scale(
    @Colors.Color::rgb(r=59, g=130, b=246).to_rgba(),
    white,
    name="blue",
  )
  assert_eq(yellow_scale.steps.length(), 10)
  // Step 500 (index 5) targets 4.55:1 AA on both yellow and blue!
  assert_true(yellow_scale.steps[5].wcag_vs_bg >= 4.5)
  assert_true(blue_scale.steps[5].wcag_vs_bg >= 4.5)
  // Perceptual CIELAB L* at step 500 should be very close across yellow and blue
  assert_true(
    (yellow_scale.steps[5].lab_l - blue_scale.steps[5].lab_l).abs() < 6.0,
  )
}

///|
test "generate_surface_scheme passes all WCAG audits in both light and dark modes" {
  let stripe_indigo = @Colors.Color::rgb(r=99, g=91, b=255)
  let light_scheme = @ColorsDesign.generate_surface_scheme(
    @ColorsDesign.ThemeSeed::light(accent=stripe_indigo),
  )
  let dark_scheme = @ColorsDesign.generate_surface_scheme(
    @ColorsDesign.ThemeSeed::dark(accent=stripe_indigo),
  )

  for entry in light_scheme.audit() {
    assert_true(entry.passed)
  }
  for entry in dark_scheme.audit() {
    assert_true(entry.passed)
  }
}

///|
test "hsl_naive_scale and contrast_matrix dimensions" {
  let seed = @Colors.Color::rgb(r=99, g=91, b=255).to_rgba()
  let naive = @ColorsDesign.hsl_naive_scale(seed, steps=10)
  assert_eq(naive.length(), 10)
  let mat = @ColorsDesign.contrast_matrix(naive)
  assert_eq(mat.length(), 10)
  assert_eq(mat[0].length(), 10)
  assert_true((mat[0][0] - 1.0).abs() < 1.0e-6)
}
