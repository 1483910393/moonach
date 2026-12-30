///|
test "IAT foreign exchange indicator controls the allowed reference type" {
  let raw = valid_iat_ach()
  check_edits(raw, [
    (2, 21, "ZZ", "ACH045", "foreign_exchange_indicator"),
    (2, 23, "1", "ACH045", "foreign_exchange_ref_indicator"),
    (2, 39, "ZZ", "ACH045", "iso_destination_country"),
    (2, 64, "ZZZ", "ACH045", "iso_originating_currency"),
    (2, 67, "ZZZ", "ACH045", "iso_destination_currency"),
    (3, 13, "0008", "ACH045", "addenda_records_count"),
    (3, 77, "X", "ACH045", "ofac_screening_indicator"),
    (3, 78, "X", "ACH045", "secondary_ofac_indicator"),
  ])
  for exchange in ["FV", "VF"] {
    let rate = change_field(raw, 2, 21, exchange + "1")
    check_edits(rate, [(2, 23, " ", "ACH045", "foreign_exchange_ref_indicator")])
  }
}

///|
test "IAT mandatory records report missing identities, addresses and delimiters" {
  let blank = @spec.repeat_char(' ', 35)
  check_edits(valid_iat_ach(), [
    (4, 4, "ZZZ", "ACH045", "transaction_type_code"),
    (4, 47, blank, "ACH045", "receiving_name"),
    (5, 4, blank, "ACH045", "originator_name"),
    (5, 39, blank, "ACH045", "originator_street_address"),
    (6, 4, blank, "ACH045", "originator_city_state"),
    (
      6,
      39,
      @spec.pad_right("US*10001", 35),
      "ACH045",
      "originator_country_postal",
    ),
    (7, 4, blank, "ACH045", "odfi_name"),
    (7, 39, "99", "ACH045", "odfi_id_qualifier"),
    (7, 41, @spec.repeat_char(' ', 34), "ACH045", "odfi_identification"),
    (7, 75, "ZZ", "ACH045", "odfi_branch_country"),
    (8, 4, blank, "ACH045", "rdfi_name"),
    (8, 39, "99", "ACH045", "rdfi_id_qualifier"),
    (8, 41, @spec.repeat_char(' ', 34), "ACH045", "rdfi_identification"),
    (8, 75, "ZZ", "ACH045", "rdfi_branch_country"),
    (9, 19, blank, "ACH045", "receiver_street_address"),
    (
      10,
      4,
      @spec.pad_right("LONDON LDN\\", 35),
      "ACH045",
      "receiver_city_state",
    ),
    (10, 39, blank, "ACH045", "receiver_country_postal"),
  ])
}

///|
test "IAT remittance and correspondent records require detail and independent sequences" {
  let raw = valid_iat_ach()
  check_edits(raw, [
    (11, 4, @spec.repeat_char(' ', 80), "ACH045", "payment_related_info"),
    (11, 84, "0002", "ACH045", "sequence_number"),
    (12, 4, @spec.repeat_char(' ', 35), "ACH045", "foreign_correspondent_name"),
    (12, 39, "99", "ACH045", "id_qualifier"),
    (12, 41, @spec.repeat_char(' ', 34), "ACH045", "id_number"),
    (12, 75, "ZZ", "ACH045", "branch_country"),
    (12, 84, "0002", "ACH045", "sequence_number"),
  ])
  // The entry trace suffix is shared across all nine addenda layouts.
  for line in 4..<13 {
    let file = @codec.parse(change_field(raw, line, 88, "0000002")).unwrap()
    expect_issue(file, "ACH045", "entry_detail_sequence", line, 88)
  }
}

///|
/// Build a one-entry IAT file without stale counts or padding obscuring the rule.
fn iat_optional(remittances : Int32, banks : Int32) -> @record.AchFile {
  let rows = valid_iat_ach().split("\n").map(fn(s) { s.to_owned() }).to_array()
  let body : Array[String] = []
  for i in 0..<10 {
    body.push(rows[i])
  }
  let count = 7 + remittances + banks
  body[2] = change_field(rows[2], 1, 13, @spec.format_int32_zero(count, 4))
  for i in 0..<remittances {
    body.push(change_field(rows[10], 1, 84, @spec.format_int32_zero(i + 1, 4)))
  }
  for i in 0..<banks {
    body.push(change_field(rows[11], 1, 84, @spec.format_int32_zero(i + 1, 4)))
  }
  body.push(rows[12])
  body.push(rows[13])
  @codec.recompute_controls(@codec.parse(body.join("\n")).unwrap())
}

///|
test "IAT permits zero to two remittances and zero to five correspondent banks" {
  for count in [(0, 0), (2, 0), (0, 5), (2, 5)] {
    let file = iat_optional(count.0, count.1)
    assert_eq(@validate.validate(file).length(), 0)
  }
  for count in [(3, 5), (2, 6)] {
    let file = iat_optional(count.0, count.1)
    expect_issue(file, "ACH045", "addenda", 3, 79)
    assert_eq(@validate.validate(file).length(), 1)
  }
}

///|
test "IAT rejects out-of-order, missing and incompatible addenda at the source record" {
  let raw = valid_iat_ach()
  let rows = raw.split("\n").map(fn(s) { s.to_owned() }).to_array()
  let swapped = change_field(change_field(raw, 5, 1, rows[5]), 6, 1, rows[4])
  expect_issue(@codec.parse(swapped).unwrap(), "ACH045", "addenda_order", 6, 2)
  let missing = change_field(raw, 5, 1, rows[3])
  expect_issue(@codec.parse(missing).unwrap(), "ACH045", "addenda", 3, 79)
  let ppd = @codec.parse(valid_ppd_ach()).unwrap()
  let payment = ppd.batches[0].entries[0].addenda[0].to_line()
  let wrong = change_field(raw, 11, 1, payment)
  expect_issue(@codec.parse(wrong).unwrap(), "ACH045", "addenda", 11, 2)
  let ret = @codec.parse(valid_dishonored_ach()).unwrap()
  let add99 = ret.batches[0].entries[0].addenda[0].to_line()
  let bad_dfi = change_field(change_field(raw, 12, 1, add99), 12, 28, "X")
  expect_issue(@codec.parse(bad_dfi).unwrap(), "ACH047", "original_dfi", 12, 28)
}
