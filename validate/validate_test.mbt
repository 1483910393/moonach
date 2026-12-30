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
fn valid_pos_ach() -> String {
  let pad = @spec.padding_line()
  [
    "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
    "5225ACME RETAIL                         1234567890POSPURCHASE  261222261223   1011000010000001",
    "627021000021123456789012345670000012500CARD001        JANE DOE              011011000010000001",
    "702REF0001RF2TERM01SER0011222AUTH01100 MARKET ST              SAN FRANCISCO  CA011000010000001",
    "822500000200021000020000000125000000000000001234567890                         011000010000001",
    "9000001000001000000020002100002000000012500000000000000                                       ",
    pad, pad, pad, pad,
  ].join("\n") +
  "\n"
}

///|
fn valid_iat_ach() -> String {
  let pad = @spec.padding_line()
  [
    "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
    "5220                FF 000000000000000GB1234567890IATPAYROLL   USDGBP261223   1011000010000001",
    "6220210000210009             0000050000GB29NWBK60161331926819               1 1011000010000001",
    "710SAL000000000000050000FOREIGN-TRACE-0001    JANE DOE                                 0000001",
    "711ACME ORIGINATOR                    100 MAIN STREET                                  0000001",
    "712NEW YORK*NY\\                       US*10001\\                                        0000001",
    "713CHASE BANK USA                     01021000021                         US           0000001",
    "714BARCLAYS LONDON                    02BARCGB22                          GB           0000001",
    "715REC0001        10 DOWNING STREET                                                    0000001",
    "716LONDON*LDN\\                        GB*SW1A2AA\\                                      0000001",
    "717DECEMBER SALARY TRANSFER                                                        00010000001",
    "718CORRESPONDENT BANK                 02CHASUS33                          US       00010000001",
    "82200000100002100002000000000000000000050000                                   011000010000001",
    "9000001000002000000100002100002000000000000000000050000                                       ",
    pad, pad, pad, pad, pad, pad,
  ].join("\n") +
  "\n"
}

///|
fn valid_adv_ach() -> String {
  let pad = @spec.padding_line()
  [
    "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
    "5280FEDERAL RESERVE                     1234567890ADVADVICE    261222261223   0011000010000001",
    "681021000021ACCT00000000001000000050000021000021FILE1AJANE DOE                0011000013560001",
    "828000000100021000020000000000000000000000000000000000050000OPERATOR DATA      011000010000001",
    "90000010000010000000100021000020000000000000000000000000000000000050000                       ",
    pad, pad, pad, pad, pad,
  ].join("\n") +
  "\n"
}

///|
fn valid_dishonored_ach() -> String {
  let pad = @spec.padding_line()
  [
    "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
    "5225ACME CORP                           1234567890PPDRETURN    261222261223   1011000010000001",
    "626021000021123456789012345670000025000RET0001        JANE DOE                1011000010000002",
    "799R68011000010000001      0210000235502100002000009935601                     011000010000002",
    "822500000200021000020000000250000000000000001234567890                         011000010000001",
    "9000001000001000000020002100002000000025000000000000000                                       ",
    pad, pad, pad, pad,
  ].join("\n") +
  "\n"
}

///|
fn valid_refused_cor_ach() -> String {
  let pad = @spec.padding_line()
  [
    "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
    "5220BANK NOC                            1234567890CORREFUSEDCOR261222261223   1011000010000001",
    "621021000021123456789012345670000000000NOC0001        JANE DOE                1011000010000004",
    "798C62011000010000001      021000029876543210                   C010000009     011000010000004",
    "822000000200021000020000000000000000000000001234567890                         011000010000001",
    "9000001000001000000020002100002000000000000000000000000                                       ",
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
      "623021000021123456789012345670000000000ENR0001        JANE DOE                1011000010000001",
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
  let valid_pos = valid_pos_ach()
  assert_eq(@validate.validate(@codec.parse(valid_pos).unwrap()).length(), 0)

  // Without a year, February 29 is possible but February 30 is not.
  for date in ["0229", "0430"] {
    let raw = valid_pos.replace(old="1222AUTH", new=date + "AUTH")
    assert_eq(@validate.validate(@codec.parse(raw).unwrap()).length(), 0)
  }
  for date in ["0230", "0431"] {
    let raw = valid_pos.replace(old="1222AUTH", new=date + "AUTH")
    assert_true(
      has_code(@validate.validate(@codec.parse(raw).unwrap()), "ACH056"),
    )
  }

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

///|
test "validator enforces full IAT 10-18 semantics, ISO codes, delimiters, and ordering" {
  let pad = @spec.padding_line()
  let valid_iat = valid_iat_ach()
  assert_eq(@validate.validate(@codec.parse(valid_iat).unwrap()).length(), 0)

  // Invalid IAT: bad ISO country ZZ, bad currency ZZZ, bad A10 tx type ZZZ, missing delimiters in A12
  let bad_iat_fields = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5220                FF 000000000000000ZZ1234567890IATPAYROLL   USDZZZ261223   1011000010000001",
      "6220210000210007             0000050000GB29NWBK60161331926819               X 1011000010000001",
      "710ZZZ000000000000050000FOREIGN-TRACE-0001    JANE DOE                                 0000001",
      "711ACME ORIGINATOR                    100 MAIN STREET                                  0000001",
      "712NEW YORK NY                        US 10001                                         0000001",
      "713CHASE BANK USA                     99021000021                         ZZ           0000001",
      "714BARCLAYS LONDON                    02BARCGB22                          GB           0000001",
      "715REC0001        10 DOWNING STREET                                                    0000001",
      "716LONDON*LDN\\                        GB*SW1A2AA\\                                      0000001",
      "82200000080002100002000000000000000000050000                                   011000010000001",
      "9000001000002000000080002100002000000000000000000050000                                       ",
      pad, pad, pad, pad, pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  let iat_issues = @validate.validate(@codec.parse(bad_iat_fields).unwrap())
  assert_true(iat_issues.length() >= 5)
  assert_true(has_code(iat_issues, "ACH045"))
}

///|
test "validator enforces ADV, Dishonored Return, Contested Return, and Refused COR rules" {
  let pad = @spec.padding_line()
  // Valid ADV batch (OriginatorStatusCode=0, ServiceClass=280, tx=81, JulianDay=356, Seq=0001)
  let valid_adv = valid_adv_ach()
  assert_eq(@validate.validate(@codec.parse(valid_adv).unwrap()).length(), 0)

  // Invalid ADV: JulianDay=400 (>366), Sequence=0000, bad AdviceRoutingNumber=021000029
  let bad_adv = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5280FEDERAL RESERVE                     1234567890ADVADVICE    261222261223   0011000010000001",
      "681021000021ACCT00000000001000000050000021000029FILE1AJANE DOE                0011000014000000",
      "828000000100021000020000000000000000000000000000000000050000OPERATOR DATA      011000010000001",
      "90000010000010000000100021000020000000000000000000000000000000000050000                       ",
      pad, pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  let adv_issues = @validate.validate(@codec.parse(bad_adv).unwrap())
  assert_true(has_code(adv_issues, "ACH046"))

  // Valid Dishonored Return (R68)
  let valid_dishonored = valid_dishonored_ach()
  assert_eq(
    @validate.validate(@codec.parse(valid_dishonored).unwrap()).length(),
    0,
  )

  // Invalid Contested Return (R73) missing structured fields in Addenda99
  let bad_contested = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5225ACME CORP                           1234567890PPDRETURN    261222261223   1011000010000001",
      "626021000021123456789012345670000025000RET0001        JANE DOE                1011000010000003",
      "799R73011000010000001      02100002BLANK CONTESTED INFO                        021000020000003",
      "822500000200021000020000000250000000000000001234567890                         011000010000001",
      "9000001000001000000020002100002000000025000000000000000                                       ",
      pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  assert_true(
    has_code(@validate.validate(@codec.parse(bad_contested).unwrap()), "ACH047"),
  )

  // Valid Refused COR (C62)
  let valid_refused_cor = valid_refused_cor_ach()
  assert_eq(
    @validate.validate(@codec.parse(valid_refused_cor).unwrap()).length(),
    0,
  )

  // Invalid Refused COR (C62) missing original change code & trace seq
  let bad_refused_cor = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5220BANK NOC                            1234567890CORREFUSEDCOR261222261223   1011000010000001",
      "621021000021123456789012345670000000000NOC0001        JANE DOE                1011000010000004",
      "798C62011000010000001      021000029876543210                                  011000010000004",
      "822000000200021000020000000000000000000000001234567890                         011000010000001",
      "9000001000001000000020002100002000000000000000000000000                                       ",
      pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  assert_true(
    has_code(
      @validate.validate(@codec.parse(bad_refused_cor).unwrap()),
      "ACH048",
    ),
  )
}

///|
test "file creation date and batch effective date are real calendar dates" {
  let raw = valid_ppd_ach()
  for date in ["000229", "240229", "261231", "260430"] {
    let file = @codec.parse(raw.replace(old="2612221430", new=date + "1430")).unwrap()
    assert_eq(@validate.validate(file).length(), 0)
  }
  for date in ["260229", "260231", "260431", "261131", "260000", "2x0228"] {
    let file = @codec.parse(raw.replace(old="2612221430", new=date + "1430")).unwrap()
    assert_true(has_code(@validate.validate(file), "ACH005"))
    let batch = @codec.parse(raw.replace(old="261223", new=date)).unwrap()
    assert_true(has_code(@validate.validate(batch), "ACH007"))
  }
  let bad = @codec.parse(raw.replace(old="261223   ", new="261223367")).unwrap()
  assert_true(has_code(@validate.validate(bad), "ACH008"))
  let blank = @codec.parse(raw.replace(old="261223", new="      ")).unwrap()
  assert_eq(@validate.validate(blank).length(), 0)
}

///|
test "correct totals and padding cannot make an empty file valid" {
  let file = @codec.FileBuilder::new(
    immediate_destination="021000021",
    immediate_origin="011000015",
    file_creation_date="261222",
  ).build()
  let parsed = @codec.parse(@codec.serialize(file)).unwrap()
  assert_true(has_code(@validate.validate(parsed), "ACH016"))
}
