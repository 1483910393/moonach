///|
test "decimal and printable ASCII checks reject invisible and look-alike digits" {
  for text in ["", " ", "-1", "+2", "4.0", "4\n", " 8", "8 ", "１２", "١٢"] {
    assert_false(@spec.is_all_digits(text))
    assert_eq(@spec.parse_uint64_digits(text), None)
    assert_eq(@spec.parse_int32_digits(text), None)
  }
  for text in ["\u001f", "\u007f", "\u0000", "é", "１"] {
    assert_false(@spec.is_ascii_printable(text))
  }
  assert_true(@spec.is_ascii_printable(" ~"))
  assert_eq(@spec.parse_int32_digits("000000000000000009"), Some(9))
  assert_eq(@spec.trim_right_spaces(" A \t  "), " A \t")
  assert_eq(@spec.trim_spaces(" \t A \t  "), "\t A \t")
  assert_eq(@spec.trim_spaces("    "), "")
}

///|
test "fixed widths truncate on the correct side and clamp out-of-range slices" {
  for
    (width, right, left, numeric) in [
      (-1, "", "", ""),
      (0, "", "", ""),
      (2, "12", "34", "34"),
      (4, "1234", "1234", "1234"),
      (6, "1234  ", "  1234", "001234"),
    ] {
    assert_eq(@spec.pad_right("1234", width), right)
    assert_eq(@spec.pad_left_space("1234", width), left)
    assert_eq(@spec.pad_left_zero("1234", width), numeric)
  }
  for (lo, hi, result) in [(-1, 2, "AB"), (1, 9, "BCD"), (6, 8, ""), (2, 1, "")] {
    assert_eq(@spec.slice_field("ABCD", lo, hi), result)
  }
  assert_eq(@spec.repeat_char('9', -1), "")
  assert_eq(@spec.slice_field("A😀B", 1, 2), "😀")
}

///|
test "routing prefix extraction and ABA check digit validation have distinct input boundaries" {
  for prefix in ["", "0210000", "021000021", "0210000X", "０2100002"] {
    assert_true(@spec.aba_check_digit(prefix) is Err(_))
  }
  assert_false(@spec.is_valid_aba_routing("0210000X1"))
  assert_eq(@spec.routing_prefix8(" 0210000 "), None)
  assert_eq(@spec.routing_prefix8(" 0210000X1 "), None)
  assert_eq(@spec.routing_prefix8(" 021000029 "), Some(2_100_002L))
  assert_false(@spec.is_valid_aba_routing("021000029"))
}

///|
test "service classes round-trip and SEC descriptions distinguish related payment types" {
  for code in [200, 220, 225, 280] {
    assert_eq(@spec.ServiceClass::parse(code).unwrap().code(), code)
  }
  let descriptions : Map[String, String] = Map([])
  for
    name in [
      "ACK", "ADV", "ARC", "ATX", "BOC", "CCD", "CIE", "COR", "CTX", "DNE", "ENR",
      "IAT", "MTE", "POP", "POS", "PPD", "RCK", "SHR", "TEL", "TRC", "TRX", "WEB",
      "XCK",
    ] {
    let description = @spec.SecCode::parse(name).unwrap().description()
    assert_true(description.length() > 3)
    assert_false(descriptions.contains(description))
    descriptions.set(description, name)
  }
  assert_eq(descriptions.get("International ACH Transaction"), Some("IAT"))
  assert_eq(descriptions.get("Automated Accounting Advice"), Some("ADV"))
}

///|
test "transaction codes classify direction and special handling across account families" {
  let kinds : Array[(@spec.TransactionKind, Array[Int32])] = [
    (Credit, [22, 32, 42, 52]),
    (Debit, [27, 37, 47, 55]),
    (PrenoteCredit, [23, 33, 43, 53]),
    (PrenoteDebit, [28, 38, 48, 56]),
    (ZeroDollarCredit, [24, 34, 44, 54]),
    (ZeroDollarDebit, [29, 39, 49]),
    (ReturnOrNocCredit, [21, 31, 41, 51]),
    (ReturnOrNocDebit, [26, 36, 46]),
    (AdvCredit, [81, 83, 85, 87]),
    (AdvDebit, [82, 84, 86, 88]),
  ]
  for (kind, codes) in kinds {
    for code in codes {
      let info = @spec.lookup_transaction_code(code).unwrap()
      assert_eq(info.code, code)
      assert_eq(info.kind, kind)
      let account = match code / 10 {
        2 => "checking"
        3 => "savings"
        4 => "gl"
        5 => "loan"
        _ => "adv"
      }
      assert_eq(info.account_type, account)
      let credit = kind
        is (Credit
        | PrenoteCredit
        | ZeroDollarCredit
        | ReturnOrNocCredit
        | AdvCredit)
      assert_eq(@spec.is_credit_tx(code), credit)
      assert_eq(@spec.is_debit_tx(code), !credit)
      assert_eq(
        @spec.is_prenote_tx(code),
        kind is (PrenoteCredit | PrenoteDebit),
      )
      assert_eq(
        @spec.is_zero_dollar_tx(code),
        kind is (ZeroDollarCredit | ZeroDollarDebit),
      )
      assert_eq(
        @spec.is_return_or_noc_tx(code),
        kind is (ReturnOrNocCredit | ReturnOrNocDebit),
      )
      assert_eq(@spec.is_adv_tx(code), account == "adv")
    }
  }
  for code in [-1, 0, 25, 35, 45, 57, 80, 89, 100] {
    assert_eq(@spec.lookup_transaction_code(code), None)
    assert_false(@spec.is_credit_tx(code))
    assert_false(@spec.is_debit_tx(code))
    assert_false(@spec.is_prenote_tx(code))
    assert_false(@spec.is_zero_dollar_tx(code))
    assert_false(@spec.is_return_or_noc_tx(code))
    assert_false(@spec.is_adv_tx(code))
  }
}

///|
test "return and change lookup distinguish code families and reserved gaps" {
  for
    (prefix, low, high, expected) in [
      ("R", 1, 47, "return"),
      ("R", 50, 53, "return"),
      ("R", 61, 62, "dishonored_return"),
      ("R", 67, 70, "dishonored_return"),
      ("R", 71, 77, "contested_return"),
      ("R", 80, 85, "iat_return"),
      ("C", 1, 13, "noc"),
      ("C", 61, 69, "refused_cor"),
    ] {
    for number in low..<(high + 1) {
      let name = prefix + @spec.format_int32_zero(number, 2)
      let result = (if prefix == "R" {
        @spec.lookup_return_code(name)
      } else {
        @spec.lookup_noc_code(name)
      }).unwrap()
      assert_eq(result.code, name)
      assert_eq(result.category, expected)
      assert_false(result.title.is_empty())
    }
  }
  for bad in ["R00", "R48", "R54", "R63", "R66", "R78", "R86", "C01", "r01"] {
    assert_eq(@spec.lookup_return_code(bad), None)
  }
  for bad in ["C00", "C14", "C60", "C70", "R01", "c01"] {
    assert_eq(@spec.lookup_noc_code(bad), None)
  }
}

///|
test "postal, IAT, currency and card code fields require canonical spelling and widths" {
  for state in ["HI", "MA", "TX", "GU", "AE", "AP", "AA"] {
    assert_true(@spec.is_valid_us_state(state))
  }
  for
    (country, currency) in [
      ("AE", "AED"),
      ("AU", "AUD"),
      ("BD", "BDT"),
      ("BR", "BRL"),
      ("CA", "CAD"),
      ("CH", "CHF"),
      ("DK", "DKK"),
      ("EG", "EGP"),
      ("FR", "EUR"),
      ("GH", "GHS"),
      ("HK", "HKD"),
      ("IN", "INR"),
      ("JP", "JPY"),
      ("KR", "KRW"),
      ("MA", "MAD"),
      ("MX", "MXN"),
      ("NZ", "NZD"),
      ("NO", "NOK"),
      ("PH", "PHP"),
      ("QA", "QAR"),
      ("SE", "SEK"),
      ("SG", "SGD"),
      ("TH", "THB"),
      ("UA", "UAH"),
      ("VN", "VND"),
      ("ZA", "ZAR"),
    ] {
    assert_true(@spec.is_valid_iso3166_country(country))
    assert_true(@spec.is_valid_iso4217_currency(currency))
    assert_false(@spec.is_valid_iso3166_country(currency))
    assert_false(@spec.is_valid_iso4217_currency(country))
  }
  for invalid in ["", "ca", "usd", "US ", " USD", "00", "ZZ", "ZZZ"] {
    assert_false(@spec.is_valid_us_state(invalid))
    assert_false(@spec.is_valid_iso3166_country(invalid))
    assert_false(@spec.is_valid_iso4217_currency(invalid))
    assert_false(@spec.is_valid_iat_tx_type(invalid))
  }
  for code in ["01", "18", "23", "38", "99"] {
    assert_true(@spec.is_valid_card_tx_type(code))
  }
  for code in ["1", "00", "05", "09", "39", "001", " 1"] {
    assert_false(@spec.is_valid_card_tx_type(code))
  }
}
