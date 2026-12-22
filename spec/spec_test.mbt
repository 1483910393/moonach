///|
test "fixed-width slicing, padding, and numeric formatting respect NACHA 94-byte rules" {
  assert_eq(@spec.record_length, 94)
  assert_eq(@spec.blocking_factor, 10)
  assert_eq(@spec.pad_right("ACME", 10), "ACME      ")
  assert_eq(@spec.pad_right("TOO LONG STRING", 6), "TOO LO")
  assert_eq(@spec.pad_left_zero("42", 6), "000042")
  assert_eq(@spec.format_int64_zero(1250L, 10), "0000001250")
  assert_eq(@spec.parse_uint64_digits("0000001250"), Some(1250L))
  assert_eq(@spec.parse_uint64_digits("12A4"), None)
  assert_eq(@spec.slice_field("0123456789", 2, 6), "2345")
  assert_eq(@spec.is_ascii_printable("ABC 123!~"), true)
  assert_eq(@spec.is_ascii_printable("BAD\tTAB"), false)
  let p = @spec.Pos::new(3, 12)
  assert_eq(p.to_string(), "line 3, col 12")
}
