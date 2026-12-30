///|
fn payroll_for_limits(
  n : Int32,
  cents : Int64,
  name~ : String = "EMPLOYEE",
) -> @record.AchFile {
  let batch = @moonach.BatchBuilder::new(
    service_class_code=220,
    company_name="CORP",
    company_identification="1234567890",
    sec_code="PPD",
    company_entry_description="PAYROLL",
    effective_entry_date="261223",
    odfi_identification="01100001",
  )
  for _ in 0..<n {
    ignore(
      batch.add_entry(
        transaction_code=22,
        rdfi_routing9="021000021",
        dfi_account_number="12345",
        amount=cents,
        individual_name=name,
      ),
    )
  }
  @moonach.FileBuilder::new(
    immediate_destination="021000021",
    immediate_origin="011000015",
    file_creation_date="261222",
  )
  .add_batch(batch.build())
  .build()
}

///|
test "checked writer rejects invalid amounts from the builder and invalid ASCII" {
  let file = payroll_for_limits(1, 9_999_999_999L)
  assert_eq(@moonach.serialize_checked(file).unwrap(), @moonach.serialize(file))
  for value in [-1L, 10_000_000_000L] {
    let invalid = payroll_for_limits(1, value)
    let issues = @moonach.validate(invalid)
    assert_eq(issues[0].code, "ACH036")
    assert_eq(issues[0].pos.line, 3)
    assert_true(@moonach.serialize_checked(invalid) is Err(_))
  }
  for name in ["A\nB", "JOSÉ"] {
    assert_true(
      @moonach.serialize_checked(payroll_for_limits(1, 1L, name~)) is Err(_),
    )
  }
}

///|
test "combined totals are checked before writing and before a merge" {
  let max = 9_999_999_999L
  let file = payroll_for_limits(100, max)
  assert_true(@moonach.serialize_checked(file) is Ok(_))
  let exact = @moonach.merge_files([file, payroll_for_limits(1, 99L)]).unwrap()
  assert_eq(exact.control.total_credit(), 999_999_999_999L)
  assert_true(@moonach.serialize_checked(exact) is Ok(_))
  assert_true(
    @moonach.merge_files([file, payroll_for_limits(1, 100L)]) is Err(_),
  )
  let over = payroll_for_limits(101, max)
  assert_true(@moonach.serialize_checked(over) is Err(_))
  assert_true(@moonach.from_json(@moonach.to_json(over)) is Err(_))
}

///|
test "a routing identifier and its check digit must fit their separate fields" {
  let file = payroll_for_limits(1, 1L)
  let entries = file.batches[0].entries
  let entry = entries[0]
  guard entry.detail is Standard(d) else { fail("Expected a standard detail") }
  entries[0] = {
    ..entry,
    detail: Standard({ ..d, rdfi_identification: "0210000", check_digit: "21", }),
  }
  assert_true(@moonach.validate(file).any(fn(issue) { issue.code == "ACH032" }))
  assert_true(@moonach.serialize_checked(file) is Err(_))
  entries[0] = { ..entry, detail: Standard({ ..d, transaction_code: 122, }), }
  assert_true(@moonach.serialize_checked(file) is Err(_))
}
