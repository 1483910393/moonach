///|
fn valid_ppd_ach() -> String {
  let pad = @spec.padding_line()
  [
    "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
    "5220ACME CORP                           1234567890PPDPAYROLL   261222261223   1011000010000001",
    "622021000021123456789012345670000050000EMP0001        JANE DOE                1011000010000001",
    "705DECEMBER PAYROLL BONUS                                                          00010000001",
    "822000000200021000020000000000000000000500001234567890                         011000010000001",
    "9000001000001000000020002100002000000000000000000050000                                       ",
    pad, pad, pad, pad,
  ].join("\n") +
  "\n"
}

///|
fn has_code(issues : Array[@record.ValidationIssue], code : String) -> Bool {
  for iss in issues {
    if iss.code == code {
      return true
    }
  }
  false
}

///|
test "valid PPD file with Addenda05 produces zero validation issues" {
  let file = @codec.parse(valid_ppd_ach()).unwrap()
  let issues = @validate.validate(file)
  assert_eq(issues.length(), 0)
}

///|
test "validator detects bad ABA check digit, mismatched Entry Hash, and credit total drift" {
  let pad = @spec.padding_line()
  let bad = [
      "101 021000029 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5220ACME CORP                           1234567890PPDPAYROLL   261222261223   1011000010000001",
      "622021000029123456789012345670000050000EMP0001        JANE DOE                0011000010000001",
      "822000000100099999990000000000000000000100001234567890                         011000010000001",
      "9000001000001000000010009999999000000000000000000010000                                       ",
      pad, pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  let file = @codec.parse(bad).unwrap()
  let issues = @validate.validate(file)
  assert_true(has_code(issues, "ACH003"))
  assert_true(has_code(issues, "ACH032"))
  assert_true(has_code(issues, "ACH026"))
  assert_true(has_code(issues, "ACH027"))
  assert_true(has_code(issues, "ACH012"))
  assert_true(has_code(issues, "ACH013"))
}

///|
test "validator detects Service Class mismatch, invalid WEB payment type, and bad Return/COR codes" {
  let pad = @spec.padding_line()
  // CreditsOnly (220) batch containing a debit tx (27) + WEB with invalid discretionary "XX" + invalid Return R99
  let bad = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5220ACME WEB                            1234567890WEBONLINE    261222261223   1011000010000001",
      "627021000021123456789012345670000025000ORD0001        BOB SMITH             XX1011000010000001",
      "799R99011000010000001      02100002BAD RETURN CODE                             021000020000001",
      "822000000200021000020000000250000000000000001234567890                         011000010000001",
      "9000001000001000000020002100002000000025000000000000000                                       ",
      pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  let file = @codec.parse(bad).unwrap()
  let issues = @validate.validate(file)
  assert_true(has_code(issues, "ACH031"))
  assert_true(has_code(issues, "ACH040"))
  assert_true(has_code(issues, "ACH047"))
}

///|
test "validator checks COR and IAT mandatory rules accurately" {
  let pad = @spec.padding_line()
  // Valid COR batch (220, tx 21, amount 0, Addenda98 C01)
  let valid_cor = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5220BANK NOC                            1234567890CORNOC CHANGE261222261223   1011000010000001",
      "621021000021123456789012345670000000000NOC0001        JANE DOE                1011000010000001",
      "798C01011000010000001      021000029876543210                                  021000020000001",
      "822000000200021000020000000000000000000000001234567890                         011000010000001",
      "9000001000001000000020002100002000000000000000000000000                                       ",
      pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  assert_eq(@validate.validate(@codec.parse(valid_cor).unwrap()).length(), 0)

  // Incomplete IAT batch missing mandatory Addenda11-16
  let bad_iat = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5220                FF 000000000000000US1234567890IATPAYROLL   USDUSD261223   1011000010000001",
      "6220210000210001             0000050000GB29NWBK60161331926819               1 1011000010000001",
      "710ANN000000000000050000FOREIGN-TRACE-0001    JANE DOE                                 0000001",
      "82200000020002100002000000000000000000050000                                   011000010000001",
      "9000001000001000000020002100002000000000000000000050000                                       ",
      pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  let iat_issues = @validate.validate(@codec.parse(bad_iat).unwrap())
  assert_true(has_code(iat_issues, "ACH045"))
}
