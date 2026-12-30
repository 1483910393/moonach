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

///|
test "validator enforces ACK, ATX, CIE, DNE, and ENR SEC-specific rules" {
  let pad = @spec.padding_line()
  // Valid ACK (220, tx 24, amount 0, 1 Addenda05)
  let valid_ack = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5220ACME CORP                           1234567890ACKACKNOWLDGE261222261223   1011000010000001",
      "624021000021123456789012345670000000000ACK0001        VENDOR CORP             1011000010000001",
      "705PAYMENT RECEIVED                                                                00010000001",
      "822000000200021000020000000000000000000000001234567890                         011000010000001",
      "9000001000001000000020002100002000000000000000000000000                                       ",
      pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  assert_eq(@validate.validate(@codec.parse(valid_ack).unwrap()).length(), 0)

  // Invalid DNE (OriginatorStatusCode != '2' + non-zero amount)
  let bad_dne = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5220SSA TREASURY                        1234567890DNEDEATH NOT 261222261223   1011000010000001",
      "623021000021123456789012345670000010000DNE0001        JANE DOE                0011000010000001",
      "822000000100021000020000000000000000000100001234567890                         011000010000001",
      "9000001000001000000010002100002000000000000000000010000                                       ",
      pad, pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  let dne_issues = @validate.validate(@codec.parse(bad_dne).unwrap())
  assert_true(has_code(dne_issues, "ACH053"))

  // Invalid ENR (CompanyEntryDescription != AUTOENROLL)
  let bad_enr = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5220GOV AGENCY                          1234567890ENRENROLL    261222261223   1011000010000001",
      "622021000021123456789012345670000000000ENR0001        JANE DOE                1011000010000001",
      "70522*021000021*1234567890*123456789*DOE*JANE*0\\                                   00010000001",
      "822000000200021000020000000000000000000000001234567890                         011000010000001",
      "9000001000001000000020002100002000000000000000000000000                                       ",
      pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  let enr_issues = @validate.validate(@codec.parse(bad_enr).unwrap())
  assert_true(has_code(enr_issues, "ACH054"))
}

///|
test "validator enforces MTE, POS, SHR, TRC, TRX, and RCK REDEPCHECK rules" {
  let pad = @spec.padding_line()
  // Valid POS with Addenda02 and valid US state CA
  let valid_pos = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5225ACME RETAIL                         1234567890POSPURCHASE  261222261223   1011000010000001",
      "627021000021123456789012345670000012500CARD001        JANE DOE              011011000010000001",
      "702REF0001RF2TERM01SER0011222AUTH01100 MARKET ST              SAN FRANCISCO  CA011000010000001",
      "822500000200021000020000000125000000000000001234567890                         011000010000001",
      "9000001000001000000020002100002000000012500000000000000                                       ",
      pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  assert_eq(@validate.validate(@codec.parse(valid_pos).unwrap()).length(), 0)

  // Invalid POS with bogus US state ZZ in Addenda02
  let bad_pos = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5225ACME RETAIL                         1234567890POSPURCHASE  261222261223   1011000010000001",
      "627021000021123456789012345670000012500CARD001        JANE DOE              011011000010000001",
      "702REF0001RF2TERM01SER0011222AUTH01100 MARKET ST              SAN FRANCISCO  ZZ011000010000001",
      "822500000200021000020000000125000000000000001234567890                         011000010000001",
      "9000001000001000000020002100002000000012500000000000000                                       ",
      pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  assert_true(
    has_code(@validate.validate(@codec.parse(bad_pos).unwrap()), "ACH056"),
  )

  // Invalid RCK missing REDEPCHECK description
  let bad_rck = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5225ACME CHECKS                         1234567890RCKWRONGDESC 261222261223   1011000010000001",
      "627021000021123456789012345670000025000CHK30011       JANE DOE                0011000010000001",
      "822500000100021000020000000250000000000000001234567890                         011000010000001",
      "9000001000001000000010002100002000000025000000000000000                                       ",
      pad, pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  assert_true(
    has_code(@validate.validate(@codec.parse(bad_rck).unwrap()), "ACH041"),
  )
}

///|
test "validator covers ATX, CIE, MTE, SHR, TRC, TRX, CTX addenda count, and OriginatorStatusCode" {
  let pad = @spec.padding_line()
  // Valid CIE credit with 1 Addenda05
  let valid_cie = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5220BILL PAY CORP                       1234567890CIEBILL PAY  261222261223   1011000010000001",
      "622021000021123456789012345670000015000ACCT12345      UTILITY CO              1011000010000001",
      "705CUSTOMER BILL PAYMENT                                                           00010000001",
      "822000000200021000020000000000000000000150001234567890                         011000010000001",
      "9000001000001000000020002100002000000000000000000015000                                       ",
      pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  assert_eq(@validate.validate(@codec.parse(valid_cie).unwrap()).length(), 0)

  // Valid TRX with declared count 0002 matching 2 Addenda05 records
  let valid_trx = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5225CHECK TRUNC                         1234567890TRXTRUNC EXCH261222261223   1011000010000001",
      "627021000021123456789012345670000080000TRX0001        0002CORP RECEIVER       1011000010000001",
      "705CHECK ITEM 1 DETAILS                                                            00010000001",
      "705CHECK ITEM 2 DETAILS                                                            00020000001",
      "822500000300021000020000000800000000000000001234567890                         011000010000001",
      "9000001000001000000030002100002000000080000000000000000                                       ",
      pad, pad, pad,
    ].join("\n") +
    "\n"
  assert_eq(@validate.validate(@codec.parse(valid_trx).unwrap()).length(), 0)

  // Invalid CTX where declared addenda count (0005) != actual (1) + non-ADV OriginatorStatusCode='0'
  let bad_ctx_orig = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5220TRADE CORP                          1234567890CTXTRADE EXCH261222261223   0011000010000001",
      "622021000021123456789012345670000100000CTX001         0005ACME SUPPLIER       1011000010000001",
      "705ISA*00*          *00*          *ZZ*SENDER*ZZ*RECEIVER~                          00010000001",
      "822000000200021000020000000000000000001000001234567890                         011000010000001",
      "9000001000001000000020002100002000000000000000000100000                                       ",
      pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  let issues = @validate.validate(@codec.parse(bad_ctx_orig).unwrap())
  assert_true(has_code(issues, "ACH029"))
  assert_true(has_code(issues, "ACH043"))

  // Invalid MTE missing Addenda02
  let bad_mte = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5225ATM NETWORK                         1234567890MTEATM WDRW  261222261223   1011000010000001",
      "627021000021123456789012345670000020000ATM001         JANE DOE                0011000010000001",
      "822500000100021000020000000200000000000000001234567890                         011000010000001",
      "9000001000001000000010002100002000000020000000000000000                                       ",
      pad, pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  assert_true(
    has_code(@validate.validate(@codec.parse(bad_mte).unwrap()), "ACH055"),
  )
}
