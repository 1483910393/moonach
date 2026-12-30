///|
fn sample_ppd_ach() -> String {
  let pad = @spec.padding_line()
  let lines = [
    "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
    "5220ACME CORP                           1234567890PPDPAYROLL   261222261223   1011000010000001",
    "622021000021123456789012345670000050000EMP0001        JANE DOE                1011000010000001",
    "705DECEMBER PAYROLL BONUS                                                          00010000001",
    "822000000200021000020000000000000000000500001234567890                         011000010000001",
    "9000001000001000000020002100002000000000000000000050000                                       ",
    pad, pad, pad, pad,
  ]
  lines.join("\n") + "\n"
}

///|
fn sample_iat_ach() -> String {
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
test "parse and serialize PPD ACH file round-trips identically with blocking padding" {
  let raw = sample_ppd_ach()
  let file = @codec.parse(raw).unwrap()
  assert_eq(file.batches.length(), 1)
  assert_eq(file.batches[0].entries.length(), 1)
  assert_eq(file.batches[0].entries[0].addenda.length(), 1)
  assert_eq(file.padding_lines, 4)
  assert_eq(file.total_lines, 10)
  assert_eq(@codec.serialize(file), raw)
}

///|
test "recompute_controls accurately derives Entry Hash mod 10^10, totals, and block count" {
  let raw = sample_ppd_ach()
  let file = @codec.parse(raw).unwrap()
  let recomputed = @codec.recompute_controls(file)
  assert_eq(recomputed.control.batch_count(), 1)
  assert_eq(recomputed.control.block_count(), 1)
  assert_eq(recomputed.control.entry_addenda_count(), 2)
  assert_eq(recomputed.control.entry_hash(), 2100002L)
  assert_eq(recomputed.control.total_debit(), 0L)
  assert_eq(recomputed.control.total_credit(), 50000L)
  assert_eq(@codec.serialize(recomputed), raw)
}

///|
test "parser rejects malformed record width, missing file control, and orphan addenda" {
  assert_true(@codec.parse("101 SHORT LINE\n") is Err(_))
  let orphan = "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001\n" +
    "705ORPHAN ADDENDA                                                                  00010000001\n"
  assert_true(@codec.parse(orphan) is Err(_))
  let unclosed = "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001\n" +
    "5220ACME CORP                           1234567890PPDPAYROLL   261222261223   1011000010000001\n"
  assert_true(@codec.parse(unclosed) is Err(_))
}

///|
test "JSON export renders structured file metadata and summary totals" {
  let file = @codec.parse(sample_ppd_ach()).unwrap()
  let json = @codec.to_json(file)
  assert_true(json.contains("\"sec_code\": \"PPD\""))
  assert_true(json.contains("\"total_credit\": 50000"))
  let summary = @codec.summary_json(file, [])
  assert_true(summary.contains("\"valid\": true"))
  assert_true(summary.contains("\"batch_count\": 1"))
}

///|
test "to_json and from_json perform lossless bidirectional round-trip for Standard, IAT, and ADV" {
  let raw = sample_ppd_ach()
  let file = @codec.parse(raw).unwrap()
  let json = @codec.to_json(file)
  let decoded = @codec.from_json(json).unwrap()
  assert_eq(@codec.serialize(decoded), raw)

  // Full IAT with Addenda 10-18 round-trip via JSON
  let pad = @spec.padding_line()
  let iat_raw = sample_iat_ach()
  let iat_file = @codec.parse(iat_raw).unwrap()
  let iat_decoded = @codec.from_json(@codec.to_json(iat_file)).unwrap()
  assert_eq(@codec.serialize(iat_decoded), iat_raw)

  // ADV round-trip via JSON
  let adv_raw = [
      "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
      "5280FEDERAL RESERVE                     1234567890ADVADVICE    261222261223   0011000010000001",
      "681021000021ACCT00000000001000000050000021000021FILE1AJANE DOE                0011000013560001",
      "828000000100021000020000000000000000000000000000000000050000OPERATOR DATA      011000010000001",
      "90000010000010000000100021000020000000000000000000000000000000000050000                       ",
      pad, pad, pad, pad, pad,
    ].join("\n") +
    "\n"
  let adv_file = @codec.parse(adv_raw).unwrap()
  let adv_decoded = @codec.from_json(@codec.to_json(adv_file)).unwrap()
  assert_eq(@codec.serialize(adv_decoded), adv_raw)
}

///|
test "FileBuilder, BatchBuilder, merge_files, flatten_batches, and split_by_sec" {
  let b1 = @codec.BatchBuilder::new(
      service_class_code=220,
      company_name="ACME CORP",
      company_identification="1234567890",
      sec_code="PPD",
      company_entry_description="PAYROLL",
      effective_entry_date="261223",
      odfi_identification="01100001",
    )
    .add_entry(
      transaction_code=22,
      rdfi_routing9="021000021",
      dfi_account_number="12345678901234567",
      amount=100000L,
      individual_name="JANE DOE",
      addenda05=["DEC BONUS"],
    )
    .build()
  let f1 = @codec.FileBuilder::new(
      immediate_destination=" 021000021",
      immediate_origin=" 011000015",
      file_creation_date="261222",
      file_creation_time="1430",
      immediate_destination_name="JPMORGAN CHASE",
      immediate_origin_name="FEDERAL RESERVE",
    )
    .add_batch(b1)
    .build()

  let b2 = @codec.BatchBuilder::new(
      service_class_code=220,
      company_name="ACME CORP",
      company_identification="1234567890",
      sec_code="PPD",
      company_entry_description="PAYROLL",
      effective_entry_date="261223",
      odfi_identification="01100001",
    )
    .add_entry(
      transaction_code=22,
      rdfi_routing9="121042882",
      dfi_account_number="9988776655",
      amount=250000L,
      individual_name="JOHN SMITH",
    )
    .build()
  let b3 = @codec.BatchBuilder::new(
      service_class_code=225,
      company_name="ACME B2B",
      company_identification="1234567890",
      sec_code="CCD",
      company_entry_description="COLLECT",
      effective_entry_date="261223",
      odfi_identification="01100001",
    )
    .add_entry(
      transaction_code=27,
      rdfi_routing9="076401251",
      dfi_account_number="5544332211",
      amount=75000L,
      individual_name="VENDOR LLC",
    )
    .build()
  let f2 = @codec.FileBuilder::new(
      immediate_destination=" 021000021",
      immediate_origin=" 011000015",
      file_creation_date="261222",
    )
    .add_batch(b2)
    .add_batch(b3)
    .build()

  let merged = @codec.merge_files([f1, f2]).unwrap()
  assert_eq(merged.batches.length(), 3)
  assert_eq(merged.control.total_credit(), 350000L)
  assert_eq(merged.control.total_debit(), 75000L)

  let flattened = @codec.flatten_batches(merged)
  assert_eq(flattened.batches.length(), 2)
  assert_eq(flattened.batches[0].entries.length(), 2)
  assert_eq(flattened.control.total_credit(), 350000L)
  assert_eq(flattened.control.total_debit(), 75000L)

  let split = @codec.split_by_sec(flattened)
  assert_eq(split.length(), 2)
  assert_eq(split[0].0, "PPD")
  assert_eq(split[0].1.batches.length(), 1)
  assert_eq(split[0].1.control.total_credit(), 350000L)
  assert_eq(split[1].0, "CCD")
  assert_eq(split[1].1.control.total_debit(), 75000L)
}

///|
/// The last header repeats the first at a different position. All others must survive.
fn check_flatten_headers(
  file : @record.AchFile,
  headers : Array[@record.BatchHeaderKind],
) -> Unit raise {
  let original = file.batches[0]
  let batches : Array[@record.Batch] = []
  for header in headers {
    batches.push({ ..original, header, })
  }
  let flat = @codec.flatten_batches({ ..file, batches, })
  assert_eq(flat.batches.length(), headers.length() - 1)
  for i, batch in flat.batches {
    assert_eq(batch.header, headers[i])
    assert_eq(batch.entries.length(), if i == 0 { 2 } else { 1 })
  }
  assert_eq(flat.control.total_credit(), 50000L * headers.length().to_int64())
}

///|
test "flatten_batches preserves distinct PPD dates and field boundaries" {
  let file = @codec.parse(sample_ppd_ach()).unwrap()
  let h = match file.batches[0].header {
    @record.BatchHeaderKind::Standard(h) => h
    _ => fail("expected a standard batch header")
  }
  check_flatten_headers(file, [
    Standard(h),
    Standard({ ..h, company_descriptive_date: "261221", batch_number: 2, }),
    Standard({ ..h, settlement_date: "357", batch_number: 3, }),
    // These two in-memory headers collide when joined with a pipe delimiter.
    Standard({
      ..h,
      company_name: "A|B",
      company_discretionary_data: "C",
      batch_number: 4,
    }),
    Standard({
      ..h,
      company_name: "A",
      company_discretionary_data: "B|C",
      batch_number: 5,
    }),
    Standard({ ..h, batch_number: 6, line_num: 22, }),
  ])
}

///|
test "flatten_batches preserves distinct IAT indicators, FX references and settlement dates" {
  let file = @codec.parse(sample_iat_ach()).unwrap()
  let h = match file.batches[0].header {
    @record.BatchHeaderKind::Iat(h) => h
    _ => fail("expected an IAT batch header")
  }
  check_flatten_headers(file, [
    Iat(h),
    Iat({ ..h, iat_indicator: "OTHER           ", batch_number: 2, }),
    Iat({ ..h, foreign_exchange_reference: "000000000000001", batch_number: 3, }),
    Iat({ ..h, settlement_date: "357", batch_number: 4, }),
    Iat({ ..h, batch_number: 5, line_num: 50, }),
  ])
}
