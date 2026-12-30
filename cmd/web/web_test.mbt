///|
test "the playground reports the bad row and never exports a partial file" {
  let source = "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001\n\""
  let report = @web.analyze(source)
  assert_true(report.contains("\"parse_error\""))
  assert_true(report.contains("\"line\":2"))
  assert_eq(@web.inspect_file(source), "")
  assert_eq(@web.recalculate(source), "")
}

///|
test "control repair preserves entries and leaves incorrect routing visible" {
  let source = [
    "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        BAD00001",
    "5220ACME CORP                           1234567890PPDPAYROLL   261222261223   1011000010000001",
    "622021000029123456789012345670000350000EMP0001        JANE DOE                0011000010000001",
    "822000000100099999990000000000000000001000001234567890                         011000010000001",
    "9000001000001000000010009999999000000000000000000100000                                       ",
  ]
  let raw = source.join("\n")
  assert_true(@web.inspect_file(raw).contains("JANE DOE"))
  assert_true(@web.analyze(raw).contains("ACH026"))
  let repaired = @web.recalculate(raw)
  assert_true(repaired.contains(source[2]))
  assert_eq(repaired.length(), 950)
  let report = @web.analyze(repaired)
  assert_true(report.contains("ACH032"))
  assert_false(report.contains("ACH026"))
  assert_eq(@web.recalculate(repaired), repaired)
}
