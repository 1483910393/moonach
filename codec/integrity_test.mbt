///|
test "terminal, change and return addenda survive JSON and follow a renumbered trace" {
  // Each payload embeds independent reference data before the final 15 digits.
  for
    (sec, service_class_code, entry_line, addenda_line) in [
      (
        "MTE", 225, "627021000021123456789012345670000020000ATM0001        JANE DOE                1011000010000001",
        "702REF0001RF2TERM01SER0011222AUTH01100 MARKET ST              SAN FRANCISCO  CA011000010000001",
      ),
      (
        "COR", 220, "621021000021123456789012345670000000000ID0001         JANE DOE                1011000010000001",
        "798C01011000010000099      0210000298765432101234                              011000010000001",
      ),
      (
        "PPD", 225, "626021000021123456789012345670000089900ID0001         ALICE CHEN              1011000010000001",
        "799R01021000020000042      02100002INSUFFICIENT FUNDS                          011000010000001",
      ),
    ] {
    let entry : @record.Entry = {
      detail: Standard(@record.parse_entry_detail(entry_line, 3).unwrap()),
      addenda: [@record.parse_addenda(addenda_line, 4).unwrap()],
    }
    let batch = @codec.BatchBuilder::new(
        service_class_code~,
        company_name="ACME",
        company_identification="1234567890",
        sec_code=sec,
        company_entry_description="PAYMENT",
        effective_entry_date="261223",
        odfi_identification="01100001",
      )
      .add_raw_entry(entry)
      .build()
    let file = @codec.FileBuilder::new(
        immediate_destination="021000021",
        immediate_origin="011000015",
        file_creation_date="261222",
      )
      .add_batch(batch)
      .build()
    let decoded = @codec.from_json(@codec.to_json(file)).unwrap()
    let roundtrip = decoded.batches[0].entries[0]
    assert_eq(roundtrip.detail.to_line(), entry_line)
    assert_eq(roundtrip.addenda[0].to_line(), addenda_line)
    let merged = @codec.merge_files([file, decoded]).unwrap()
    let flat = @codec.flatten_batches(merged)
    let result = @codec.parse(@codec.serialize_checked(flat).unwrap()).unwrap()
    let entries = result.batches[0].entries
    assert_eq(result.batches.length(), 1)
    assert_eq(result.control.entry_addenda_count(), 4)
    assert_eq(entries.length(), 2)
    assert_eq(entries[0].addenda[0].to_line(), addenda_line)
    assert_eq(entries[1].detail.trace_number(), "011000010000002")
    assert_eq(
      entries[1].addenda[0].to_line(),
      @spec.slice_field(addenda_line, 0, 79) + "011000010000002",
    )
    assert_eq(decoded.batches[0].entries[0].addenda[0].to_line(), addenda_line)
  }
}

///|
test "splitting a mixed ADV file preserves repeated SEC order and restores standard control width" {
  assert_eq(
    @codec.merge_files([]),
    Err("merge_files requires at least one ACH file"),
  )
  let (adv, _) = adv_trace_fixture()
  let ppd = @codec.parse(sample_ppd_ach()).unwrap()
  let merged = @codec.merge_files([ppd, adv, ppd]).unwrap()
  assert_true(merged.control is Adv(_))
  let groups = @codec.split_by_sec(merged)
  assert_eq(groups.length(), 2)
  let (first, standard) = groups[0]
  let (second, advice) = groups[1]
  assert_eq(first, "PPD")
  assert_eq(second, "ADV")
  assert_eq(standard.batches.length(), 2)
  assert_eq(standard.batches[1].header.batch_number(), 2)
  assert_eq(standard.batches[1].control.batch_number(), 2)
  assert_eq(standard.control.total_credit(), 100000L)
  assert_eq(standard.control.entry_hash(), 4200004L)
  assert_eq(standard.control.entry_addenda_count(), 4)
  assert_eq(standard.padding_lines, 0)
  assert_true(standard.control is Standard(_))
  assert_true(advice.control is Adv(_))
  assert_eq(advice.batches[0].header.batch_number(), 1)
  assert_eq(advice.control.total_credit(), 50000L)
  for subfile in [standard, advice] {
    let raw = @codec.serialize_checked(subfile).unwrap()
    let parsed = @codec.parse(raw).unwrap()
    assert_eq(parsed.control.to_line(), subfile.control.to_line())
    assert_eq(parsed.total_lines, 10)
  }
}

///|
test "nine-digit JSON destinations preserve the leading routing zero in ten-byte header fields" {
  let input = "{\"file_header\":{\"immediate_destination\":\"021000021\",\"immediate_origin\":\"011000015\"},\"batches\":[]}"
  let file = @codec.from_json(input).unwrap()
  assert_eq(file.header.immediate_destination, " 021000021")
  assert_eq(file.header.immediate_origin, " 011000015")
  assert_eq(
    @spec.slice_field(file.header.to_line(), 3, 23),
    " 021000021 011000015",
  )
}

///|
fn expect_encoding_error(
  file : @record.AchFile,
  row : Int32,
  col : Int32,
  reason : String,
) -> Unit raise {
  match @codec.serialize_checked(file) {
    Err(e) => {
      assert_eq(e.pos, @spec.Pos::new(row, col))
      assert_true(e.message.contains(reason))
    }
    Ok(_) => fail("encoded an invalid file, expected \{reason}")
  }
}

///|
test "checked writer checks each control layout and supplied totals before formatting" {
  let (adv, _) = adv_trace_fixture()
  let file = @codec.parse(sample_ppd_ach()).unwrap()
  let batch = file.batches[0]
  let other = adv.batches[0]
  let wrong_entry = { ..batch, entries: other.entries, }
  expect_encoding_error(
    { ..file, batches: [wrong_entry], },
    3,
    1,
    "Entry layout",
  )
  let wrong_batch = { ..batch, control: other.control, }
  expect_encoding_error(
    { ..file, batches: [wrong_batch], },
    5,
    1,
    "Batch control layout",
  )
  expect_encoding_error(
    { ..file, control: adv.control, },
    adv.control.line_num(),
    1,
    "File control layout",
  )
  guard batch.control is Standard(bc) else {
    fail("expected standard batch control")
  }
  guard file.control is Standard(fc) else {
    fail("expected standard file control")
  }
  for invalid in [-1L, 1_000_000_000_000L] {
    let bad_batch = {
      ..batch,
      control: Standard({ ..bc, total_debit: invalid, }),
    }
    expect_encoding_error(
      { ..file, batches: [bad_batch], },
      5,
      21,
      "Batch control amounts",
    )
    let bad_file = {
      ..file,
      control: Standard({ ..fc, total_credit: invalid, }),
    }
    expect_encoding_error(bad_file, 6, 32, "File control amounts")
  }
}

///|
test "checked writer detects cumulative debit overflow and 18-digit IAT addenda overflow" {
  let file = @codec.parse(sample_ppd_ach()).unwrap()
  let batch = file.batches[0]
  guard batch.entries[0].detail is Standard(detail) else {
    fail("expected standard entry")
  }
  let debit : @record.Entry = {
    detail: Standard({
      ..detail,
      transaction_code: 27,
      amount: 9_999_999_999L,
      addenda_indicator: 0,
    }),
    addenda: [],
  }
  // The 101st debit crosses the 12-digit limit although each entry fits.
  let many = { ..batch, entries: Array::make(101, debit), }
  expect_encoding_error(
    { ..file, batches: [many], },
    103,
    1,
    "Batch debit total",
  )
  let iat = @codec.parse(sample_iat_ach()).unwrap()
  let international = iat.batches[0]
  let entry = international.entries[0]
  guard entry.addenda[0] is A10(a) else { fail("expected Addenda10") }
  for invalid in [-1L, 1_000_000_000_000_000_000L] {
    let modified = {
      ..entry,
      addenda: [A10({ ..a, foreign_payment_amount: invalid, })],
    }
    let changed = { ..international, entries: [modified], }
    expect_encoding_error(
      { ..iat, batches: [changed], },
      4,
      7,
      "ForeignPaymentAmount",
    )
  }
}
