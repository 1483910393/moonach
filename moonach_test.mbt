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

  // End-to-end JSON round-trip + builder + merge/flatten/split + validate == 0 issues
  let from_j = @moonach.from_json(@moonach.to_json(file)).unwrap()
  assert_eq(@moonach.serialize(from_j), raw)
  assert_eq(@moonach.validate(from_j).length(), 0)

  let built_batch = @moonach.BatchBuilder::new(
      service_class_code=220,
      company_name="ACME CORP",
      company_identification="1234567890",
      sec_code="PPD",
      company_entry_description="PAYROLL",
      company_descriptive_date="261222",
      effective_entry_date="261223",
      odfi_identification="01100001",
    )
    .add_entry(
      transaction_code=22,
      rdfi_routing9="021000021",
      dfi_account_number="12345678901234567",
      amount=50000L,
      individual_name="ALICE CHEN",
      addenda05=["YEAR END BONUS"],
    )
    .build()
  let built_file = @moonach.FileBuilder::new(
      immediate_destination=" 021000021",
      immediate_origin=" 011000015",
      file_creation_date="261222",
      file_creation_time="1430",
      immediate_destination_name="JPMORGAN CHASE",
      immediate_origin_name="FEDERAL RESERVE",
    )
    .add_batch(built_batch)
    .build()
  assert_eq(@moonach.validate(built_file).length(), 0)
  let merged = @moonach.merge_files([file, built_file]).unwrap()
  assert_eq(@moonach.validate(merged).length(), 0)
  let flattened = @moonach.flatten_batches(merged)
  assert_eq(@moonach.validate(flattened).length(), 0)
  assert_eq(flattened.batches.length(), 1)
  assert_eq(flattened.batches[0].entries.length(), 3)
  let split = @moonach.split_by_sec(flattened)
  assert_eq(split.length(), 1)
  assert_eq(@moonach.validate(split[0].1).length(), 0)
}
