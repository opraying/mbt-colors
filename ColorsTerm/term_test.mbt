///| Tests for `ColorsTerm`: TrueColor, xterm-256, and ANSI-16 quantization & escapes.

///|
test "xterm 256 and ANSI 16 quantization and escapes" {
  let red = @Colors.Color::from_rgb_hex(0xFF0000U)
  assert_eq(@ColorsTerm.to_xterm256(red), 196)
  assert_eq(@ColorsTerm.xterm256_to_color(196).packed, 0xFF0000FFU)
  assert_eq(@ColorsTerm.to_ansi16(red), 9)
  assert_eq(@ColorsTerm.ansi_fg(red), "\u001b[38;2;255;0;0m")
  assert_eq(@ColorsTerm.ansi_fg(red, mode=Ansi256), "\u001b[38;5;196m")
  assert_eq(@ColorsTerm.ansi_fg(red, mode=Ansi16), "\u001b[91m")
  assert_eq(@ColorsTerm.ansi_bg(red, mode=Ansi16), "\u001b[101m")
}
