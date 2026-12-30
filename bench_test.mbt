///|
fn make_bench_ach(num_entries : Int32) -> String {
  let builder = @moonach.BatchBuilder::new(
    service_class_code=220,
    company_name="BENCHMARK CORP",
    company_identification="1234567890",
    sec_code="PPD",
    company_entry_description="PAYROLL",
    effective_entry_date="261223",
    odfi_identification="01100001",
  )
  for i = 0; i < num_entries; i = i + 1 {
    let routing = if i % 2 == 0 { "021000021" } else { "121042882" }
    let _ = builder.add_entry(
      transaction_code=22,
      rdfi_routing9=routing,
      dfi_account_number="12345678901234567",
      amount=50000L + i.to_int64() * 100L,
      identification_number="EMP\{i}",
      individual_name="EMPLOYEE \{i}",
      addenda05=["PAYROLL PERIOD 2026-12"],
    )
  }
  let file = @moonach.FileBuilder::new(
      immediate_destination=" 021000021",
      immediate_origin=" 011000015",
      file_creation_date="261222",
      file_creation_time="1430",
      immediate_destination_name="JPMORGAN CHASE",
      immediate_origin_name="FEDERAL RESERVE",
    )
    .add_batch(builder.build())
    .build()
  @moonach.serialize(file)
}

///|
test "bench: parse, validate, serialize, and JSON round-trip" (b : @bench.T) {
  let raw_10 = make_bench_ach(10)
  let raw_100 = make_bench_ach(100)
  let raw_1000 = make_bench_ach(1000)
  let parsed_100 = @moonach.parse(raw_100).unwrap()
  let parsed_1000 = @moonach.parse(raw_1000).unwrap()

  b.bench(name="parse_10_entries", fn() { b.keep(@moonach.parse(raw_10)) })
  b.bench(name="parse_100_entries", fn() { b.keep(@moonach.parse(raw_100)) })
  b.bench(name="parse_1000_entries", fn() { b.keep(@moonach.parse(raw_1000)) })
  b.bench(name="validate_100_entries", fn() {
    b.keep(@moonach.validate(parsed_100))
  })
  b.bench(name="validate_1000_entries", fn() {
    b.keep(@moonach.validate(parsed_1000))
  })
  b.bench(name="recompute_and_serialize_100", fn() {
    b.keep(@moonach.serialize(@moonach.recompute_controls(parsed_100)))
  })
  b.bench(name="json_roundtrip_100", fn() {
    let j = @moonach.to_json(parsed_100)
    b.keep(@moonach.from_json(j))
  })
}
