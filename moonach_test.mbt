///|
test "root facade end-to-end parse, validate, recompute_controls, serialize, and JSON summary" {
  let pad = @spec.padding_line()
  let raw = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5220ACME CORP                           1234567890PPDPAYROLL   261222261223   1011000010000001",
      "622021000021123456789012345670000350000EMP0001        JANE DOE                1011000010000001",
      "705DECEMBER PAYROLL - SALARY + BONUS                                               00010000001",
      "632121042882987654321000     0000175050EMP0002        JOHN SMITH              0011000010000002",
      "822000000300142042900000000000000000005250501234567890                         011000010000001",
      "9000001000001000000030014204290000000000000000000525050                                       ",
      pad, pad, pad,
    ].join("\n") +
    "\n"

  let file = @moonach.parse(raw).unwrap()
  let issues = @moonach.validate(file)
  assert_eq(issues.length(), 0)
  assert_eq(@moonach.serialize(@moonach.recompute_controls(file)), raw)
  assert_eq(@moonach.aba_check_digit("12104288"), Ok('2'))
  assert_eq(@moonach.is_valid_aba_routing("121042882"), true)
  assert_true(@moonach.lookup_return_code("R01") is Some(_))
  assert_true(@moonach.lookup_noc_code("C01") is Some(_))
  let summary = @moonach.summary_json(file)
  assert_true(summary.contains("\"valid\": true"))
  assert_true(summary.contains("\"total_credit_cents\": 525050"))
  assert_true(summary.contains("\"entry_hash\": 14204290"))
}
