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

///|
test "ABA routing number modulo-10 check digit calculation and validation" {
  // Known real US ABA routing numbers: Chase 021000021, Fed Boston 011000015, Wells Fargo 121042882, 076401251
  assert_eq(@spec.aba_check_digit("02100002"), Ok('1'))
  assert_eq(@spec.aba_check_digit("01100001"), Ok('5'))
  assert_eq(@spec.aba_check_digit("12104288"), Ok('2'))
  assert_eq(@spec.aba_check_digit("07640125"), Ok('1'))
  assert_eq(@spec.is_valid_aba_routing("021000021"), true)
  assert_eq(@spec.is_valid_aba_routing("021000029"), false)
  assert_eq(@spec.is_valid_aba_routing("02100002"), false)
  assert_eq(@spec.is_valid_aba_routing("02100002A"), false)
  assert_eq(@spec.routing_prefix8("021000021"), Some(2100002L))
}

///|
test "all 23 NACHA SEC codes round-trip cleanly" {
  let all_secs = [
    "ACK", "ADV", "ARC", "ATX", "BOC", "CCD", "CIE", "COR", "CTX", "DNE", "ENR",
    "IAT", "MTE", "POP", "POS", "PPD", "RCK", "SHR", "TEL", "TRC", "TRX", "WEB",
    "XCK",
  ]
  assert_eq(all_secs.length(), 23)
  for s in all_secs {
    let parsed = @spec.SecCode::parse(s)
    assert_true(parsed is Some(_))
    assert_eq(parsed.unwrap().as_str(), s)
  }
  assert_eq(@spec.SecCode::parse("ZZZ"), None)
}

///|
test "NACHA service classes, transaction codes, return codes, and NOC codes" {
  assert_eq(@spec.ServiceClass::parse(200), Some(@spec.Mixed))
  assert_eq(@spec.ServiceClass::parse(220), Some(@spec.CreditsOnly))
  assert_eq(@spec.ServiceClass::parse(225), Some(@spec.DebitsOnly))
  assert_eq(
    @spec.ServiceClass::parse(280),
    Some(@spec.AutomatedAccountingAdvice),
  )
  assert_eq(@spec.ServiceClass::parse(299), None)

  assert_eq(@spec.is_credit_tx(22), true)
  assert_eq(@spec.is_debit_tx(27), true)
  assert_eq(@spec.is_prenote_tx(23), true)
  assert_eq(@spec.is_zero_dollar_tx(24), true)
  assert_eq(@spec.is_adv_tx(81), true)
  assert_true(@spec.lookup_transaction_code(32) is Some(_))
  assert_eq(@spec.lookup_transaction_code(99), None)

  assert_true(@spec.lookup_return_code("R01") is Some(_))
  assert_true(@spec.lookup_return_code("R61") is Some(_))
  assert_true(@spec.lookup_return_code("R71") is Some(_))
  assert_true(@spec.lookup_return_code("R85") is Some(_))
  assert_eq(@spec.lookup_return_code("R99"), None)

  assert_true(@spec.lookup_noc_code("C01") is Some(_))
  assert_true(@spec.lookup_noc_code("C13") is Some(_))
  assert_true(@spec.lookup_noc_code("C61") is Some(_))
  assert_eq(@spec.lookup_noc_code("C99"), None)
}

///|
test "US state, ISO 3166-1 country, ISO 4217 currency, and IAT tx type code tables" {
  assert_eq(@spec.is_valid_us_state("CA"), true)
  assert_eq(@spec.is_valid_us_state("NY"), true)
  assert_eq(@spec.is_valid_us_state("DC"), true)
  assert_eq(@spec.is_valid_us_state("PR"), true)
  assert_eq(@spec.is_valid_us_state("ZZ"), false)

  assert_eq(@spec.is_valid_iso3166_country("US"), true)
  assert_eq(@spec.is_valid_iso3166_country("GB"), true)
  assert_eq(@spec.is_valid_iso3166_country("CN"), true)
  assert_eq(@spec.is_valid_iso3166_country("DE"), true)
  assert_eq(@spec.is_valid_iso3166_country("ZZ"), false)

  assert_eq(@spec.is_valid_iso4217_currency("USD"), true)
  assert_eq(@spec.is_valid_iso4217_currency("EUR"), true)
  assert_eq(@spec.is_valid_iso4217_currency("GBP"), true)
  assert_eq(@spec.is_valid_iso4217_currency("CNY"), true)
  assert_eq(@spec.is_valid_iso4217_currency("XXX"), true)
  assert_eq(@spec.is_valid_iso4217_currency("ZZZ"), false)

  assert_eq(@spec.is_valid_iat_tx_type("ANN"), true)
  assert_eq(@spec.is_valid_iat_tx_type("SAL"), true)
  assert_eq(@spec.is_valid_iat_tx_type("WEB"), true)
  assert_eq(@spec.is_valid_iat_tx_type("ZZZ"), false)
}

///|
test "decimal parsers reject overflow before multiplication or narrowing" {
  assert_eq(
    @spec.parse_uint64_digits("09223372036854775807"),
    Some(9_223_372_036_854_775_807L),
  )
  for
    text in [
      "9223372036854775808", "18446744073709551616", "99999999999999999999",
    ] {
    assert_eq(@spec.parse_uint64_digits(text), None)
    assert_eq(@spec.parse_int32_digits(text), None)
  }
  assert_eq(@spec.parse_int32_digits("2147483647"), Some(2_147_483_647))
  assert_eq(@spec.parse_int32_digits("2147483648"), None)
}
