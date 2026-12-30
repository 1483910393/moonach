///|
test "PPD trace rollover skips later originals and updates Addenda05" {
  let builder = @codec.FileBuilder::new(
    immediate_destination=" 021000021",
    immediate_origin=" 011000015",
    file_creation_date="261222",
  )
  for suffix in ["9999999", "9999999", "0000001", "9999999"] {
    let batch = @codec.BatchBuilder::new(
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
        dfi_account_number="123456789",
        amount=50000L,
        individual_name="JANE DOE",
        trace_number="01100001" + suffix,
        addenda05=["DEC BONUS"],
      )
      .build()
    let _ = builder.add_batch(batch)
  }
  let flat = @codec.flatten_batches(builder.build())
  assert_eq(flat.batches.length(), 1)
  let entries = flat.batches[0].entries
  assert_eq(entries.length(), 4)
  for i, seq in [9_999_999, 2, 1, 3] {
    assert_eq(
      entries[i].detail.trace_number(),
      "01100001" + @spec.format_int32_zero(seq, 7),
    )
    match entries[i].addenda[0] {
      @record.Addenda::A05(a) => assert_eq(a.entry_detail_sequence, seq)
      _ => fail("expected Addenda05")
    }
  }
  assert_eq(flat.control.total_credit(), 200000L)
}

///|
fn adv_trace_fixture() -> (@record.AchFile, @record.AdvEntryDetail) raise {
  let pad = @spec.padding_line()
  let raw = [
    "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001",
    "5280FEDERAL RESERVE                     1234567890ADVADVICE    261222261223   0011000010000001",
    "681021000021ACCT00000000001000000050000021000021FILE1AJANE DOE                0011000013560001",
    "828000000100021000020000000000000000000000000000000000050000OPERATOR DATA      011000010000001",
    "90000010000010000000100021000020000000000000000000000000000000000050000                       ",
    pad, pad, pad, pad, pad,
  ].join("\n")
  let file = @codec.parse(raw).unwrap()
  match file.batches[0].entries[0].detail {
    @record.EntryDetailKind::Adv(a) => (file, a)
    _ => fail("expected an ADV entry")
  }
}

///|
fn adv_trace_entry(
  a : @record.AdvEntryDetail,
  routing : String,
  day : String,
  seq : Int32,
) -> @record.Entry {
  {
    detail: @record.EntryDetailKind::Adv({
      ..a,
      ach_operator_routing: routing,
      julian_day: day,
      sequence_number: @spec.format_int32_zero(seq, 4),
    }),
    addenda: [],
  }
}

///|
test "ADV trace rollover reserves later originals per operator and Julian day" {
  let (file, a) = adv_trace_fixture()
  let batch = file.batches[0]
  let a_max = adv_trace_entry(a, "02100002", "356", 9999)
  let b_max = adv_trace_entry(a, "02100002", "357", 9999)
  let c_max = adv_trace_entry(a, "01100001", "356", 9999)
  let a_first = adv_trace_entry(a, "02100002", "356", 1)
  let batches : Array[@record.Batch] = [
    { ..batch, entries: [a_max, b_max, c_max], },
    { ..batch, entries: [a_max, b_max, c_max, a_first], },
    { ..batch, entries: [a_max], },
  ]
  let flat = @codec.flatten_batches({ ..file, batches, })
  assert_eq(flat.batches.length(), 1)
  let expected = [
    "021000023569999", "021000023579999", "011000013569999", "021000023560002", "021000023570001",
    "011000013560001", "021000023560001", "021000023560003",
  ]
  let parsed = @codec.parse(@codec.serialize(flat)).unwrap()
  assert_eq(parsed.batches[0].entries.length(), expected.length())
  for i, entry in parsed.batches[0].entries {
    assert_eq(entry.detail.trace_number(), expected[i])
  }
}

///|
test "ADV trace exhaustion preserves original batches without dropping entries" {
  let (file, a) = adv_trace_fixture()
  let batch = file.batches[0]
  let entries : Array[@record.Entry] = []
  for i in 1..<10000 {
    entries.push(adv_trace_entry(a, "01100001", "356", i))
  }
  let full : @record.Batch = { ..batch, entries, }
  let input = @codec.recompute_controls({ ..file, batches: [full, batch], })
  let flat = @codec.flatten_batches(input)
  assert_eq(flat.batches.length(), 2)
  assert_eq(flat.batches[0].entries.length(), 9999)
  assert_eq(
    flat.batches[0].entries[9998].detail.trace_number(),
    "011000013569999",
  )
  assert_eq(flat.batches[1].entries, batch.entries)
  assert_eq(flat.control.total_credit(), input.control.total_credit())
  assert_eq(flat.control.entry_addenda_count(), 10000)
}
