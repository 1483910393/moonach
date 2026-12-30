///|
fn amount_json(sec : String, fields : String) -> String {
  "{\"file_header\":{},\"batches\":[{\"sec_code\":\"\{sec}\",\"entries\":[{\{fields}}]}]}"
}

///|
test "JSON never coerces a missing, signed, fractional or malformed amount" {
  for sec in ["PPD", "IAT", "ADV"] {
    assert_true(@codec.from_json(amount_json(sec, "")) is Err(_))
    for
      raw in [
        "-123", "-0", "123.9", "0.0", "1.00000000000000001", "1e3", "1e-300", "true",
        "null", "[]", "{}", "\"\"", "\"xx\"", "\"-1\"", "\"1.9\"", "\" 1\"", "18446744073709551616",
      ] {
      let input = amount_json(sec, "\"amount\":\{raw}")
      assert_true(@codec.from_json(input) is Err(_))
    }
  }
  let duplicate = amount_json("PPD", "\"amount\":1,\"amount\":2")
  assert_true(@codec.from_json(duplicate) is Err(_))
  let bad_code = amount_json(
    "PPD", "\"amount\":1,\"transaction_code\":4294967318",
  )
  assert_true(@codec.from_json(bad_code) is Err(_))
}

///|
test "JSON enforces the 10 and 12 digit entry amount boundaries" {
  for sec in ["PPD", "IAT", "ADV"] {
    let limit = if sec == "ADV" { 999_999_999_999L } else { 9_999_999_999L }
    for value in [0L, limit] {
      let input = amount_json(sec, "\"amount\":\{value}")
      let file = @codec.from_json(input).unwrap()
      assert_eq(file.batches[0].entries[0].detail.amount(), value)
    }
    let too_large = amount_json(sec, "\"amount\":\{limit + 1L}")
    assert_true(@codec.from_json(too_large) is Err(_))
  }
  let padded = amount_json("PPD", "\"amount\":\"0000000123\"")
  let file = @codec.from_json(padded).unwrap()
  assert_eq(file.control.total_credit(), 123L)
}

///|
test "Addenda10 preserves all 18 digits without a floating point conversion" {
  for raw in ["900719925474099201", "999999999999999999"] {
    let fields = "\"amount\":1,\"addenda\":[{\"type_code\":\"10\",\"foreign_payment_amount\":\{raw}}]"
    let file = @codec.from_json(amount_json("IAT", fields)).unwrap()
    let restored = @codec.from_json(@codec.to_json(file)).unwrap()
    let line = restored.batches[0].entries[0].addenda[0].to_line()
    assert_eq(@spec.slice_field(line, 6, 24), raw)
  }
  for raw in ["-1", "1.1", "1000000000000000000", "false"] {
    let fields = "\"amount\":1,\"addenda\":[{\"type_code\":\"10\",\"foreign_payment_amount\":\{raw}}]"
    assert_true(@codec.from_json(amount_json("IAT", fields)) is Err(_))
  }
}

///|
test "JSON controls reject invalid amounts even if other controls are omitted" {
  for raw in ["-1", "12.5", "1000000000000", "\"invalid\""] {
    let batch = "{\"file_header\":{},\"batches\":[{\"control\":{\"total_debit\":0,\"total_credit\":\{raw}}}]}"
    let file = "{\"file_header\":{},\"batches\":[],\"file_control\":{\"total_debit\":\{raw},\"total_credit\":0}}"
    assert_true(@codec.from_json(batch) is Err(_))
    assert_true(@codec.from_json(file) is Err(_))
  }
  let overflow = "{\"file_header\":{},\"batches\":[],\"file_control\":{\"kind\":\"adv\",\"total_debit\":18446744073709551616,\"total_credit\":0}}"
  assert_true(@codec.from_json(overflow) is Err(_))
}

///|
test "JSON recomputation rejects a 13 digit standard credit total" {
  let entries : Array[String] = []
  for _ in 0..<101 {
    entries.push("{\"amount\":9999999999}")
  }
  let body = entries.join(",")
  let input = "{\"file_header\":{},\"batches\":[{\"entries\":[\{body}]}]}"
  assert_true(@codec.from_json(input) is Err(_))
}

///|
test "20-column ADV controls reject overflow instead of wrapping to zero" {
  let batch_prefix = "82800000010002100002"
  let file_prefix = "9000001000001000000010002100002"
  let credit = "00000000000000050000"
  let batch_tail = "OPERATOR DATA      011000010000001"
  let file_tail = @spec.repeat_char(' ', 23)
  let max = "09223372036854775807"
  let line = file_prefix + max + credit + file_tail
  let parsed = @record.parse_adv_file_control(line, 5).unwrap()
  assert_eq(parsed.total_debit, 9_223_372_036_854_775_807L)
  assert_eq(parsed.to_line(), line)
  for
    bad in [
      "09223372036854775808", "18446744073709551616", "99999999999999999999",
    ] {
    let batch = batch_prefix + bad + credit + batch_tail
    let file = file_prefix + bad + credit + file_tail
    assert_eq(batch.length(), 94)
    assert_eq(file.length(), 94)
    assert_true(@record.parse_adv_batch_control(batch, 4) is Err(_))
    assert_true(@record.parse_adv_file_control(file, 5) is Err(_))
  }
}

///|
test "JSON rejects mismatched layouts and truncating identifier conversions" {
  for
    field in [
      "\"transaction_code\":122", "\"kind\":\"adv\"", "\"kind\":\"other\"", "\"dfi_account_number\":\"123456789012345678\"",
      "\"dfi_account_number\":123", "\"check_digit\":\"21\"", "\"individual_name\":\"A\\nB\"",
    ] {
    assert_true(
      @codec.from_json(amount_json("PPD", "\"amount\":10," + field)) is Err(_),
    )
  }
  let bad_ctl = "{\"file_header\":{},\"batches\":[{\"sec_code\":\"PPD\"}],\"file_control\":{\"kind\":\"adv\",\"total_debit\":0,\"total_credit\":0}}"
  assert_true(@codec.from_json(bad_ctl) is Err(_))
  let adv = "{\"file_header\":{},\"batches\":[{\"sec_code\":\"ADV\"}],\"file_control\":{\"total_debit\":0,\"total_credit\":0}}"
  let file = @codec.from_json(adv).unwrap()
  assert_true(file.control is Adv(_))
  let wrong = adv.replace(
    old="\"total_debit\":0",
    new="\"kind\":\"standard\",\"total_debit\":0",
  )
  assert_true(@codec.from_json(wrong) is Err(_))
}
