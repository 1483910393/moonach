///|
test "contiguous PPD and IAT records parse exactly as LF, CRLF or CR files" {
  for raw in [sample_ppd_ach(), sample_iat_ach()] {
    let expected = @codec.parse(raw).unwrap()
    for separator in ["", "\r\n", "\r"] {
      let input = raw.replace_all(old="\n", new=separator)
      let parsed = @codec.parse(input).unwrap()
      assert_eq(parsed, expected)
      assert_eq(@codec.serialize(parsed), raw)
    }
  }
}

///|
test "contiguous streams keep record positions across hundreds of entries" {
  let batch = @codec.BatchBuilder::new(
    service_class_code=220,
    company_name="ACME CORP",
    company_identification="1234567890",
    sec_code="PPD",
    company_entry_description="PAYROLL",
    effective_entry_date="261223",
    odfi_identification="01100001",
  )
  for i in 0..<512 {
    let _ = batch.add_entry(
      transaction_code=22,
      rdfi_routing9="021000021",
      dfi_account_number="123456789",
      amount=100L + i.to_int64(),
      individual_name="EMPLOYEE \{i}",
    )
  }
  let file = @codec.FileBuilder::new(
      immediate_destination=" 021000021",
      immediate_origin=" 011000015",
      file_creation_date="261222",
    )
    .add_batch(batch.build())
    .build()
  let raw = @codec.serialize(file)
  let stream = raw.replace_all(old="\n", new="")
  let parsed = @codec.parse(stream).unwrap()
  assert_eq(parsed.total_lines, 520)
  assert_eq(parsed.batches[0].entries.length(), 512)
  assert_eq(parsed.batches[0].entries[511].detail.amount(), 611L)
  assert_eq(@codec.serialize(parsed), raw)
}

///|
test "contiguous records preserve empty, incomplete and non-ASCII diagnostics" {
  let stream = sample_ppd_ach().replace_all(old="\n", new="")
  assert_eq(
    @codec.parse(""),
    Err(@record.ParseError::new(1, 1, "empty ACH input")),
  )
  for suffix in ["x", "\u{1F600}"] {
    assert_eq(
      @codec.parse(stream + suffix),
      Err(
        @record.ParseError::new(
          1, 1, "unseparated ACH stream length (941) is not a multiple of 94",
        ),
      ),
    )
  }
  for invalid in ["JÄNE", "J\tNE"] {
    assert_eq(
      @codec.parse(stream.replace_all(old="JANE", new=invalid)),
      Err(
        @record.ParseError::new(
          3, 1, "record contains non-printable ASCII character",
        ),
      ),
    )
  }
  // A trailing separator means this is one overlong line, not ten records.
  assert_eq(
    @codec.parse(stream + "\n"),
    Err(
      @record.ParseError::new(
        1, 1, "record must be exactly 94 characters, got 940",
      ),
    ),
  )
}
