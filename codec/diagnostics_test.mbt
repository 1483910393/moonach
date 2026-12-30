///|
fn expect_record_error(
  records : Array[String],
  row : Int32,
  col : Int32,
  reason : String,
) -> Unit raise {
  match @codec.parse(records.join("\n")) {
    Err(e) => {
      assert_eq(e.pos, @spec.Pos::new(row, col))
      assert_true(e.message.contains(reason))
    }
    Ok(_) =>
      fail("parser accepted invalid record order or data, expected \{reason}")
  }
}

///|
test "reader reports the first illegal transition in a partial or reordered file" {
  let file = @codec.parse(sample_ppd_ach()).unwrap()
  let batch = file.batches[0]
  let header = file.header.to_line()
  let start = batch.header.to_line()
  let entry = batch.entries[0].detail.to_line()
  let add = batch.entries[0].addenda[0].to_line()
  let end_batch = batch.control.to_line()
  let end_file = file.control.to_line()
  let pad = @spec.padding_line()
  for
    (lines, row, reason) in [
      ([start], 1, "expected FileHeader"),
      ([header, header], 2, "duplicate FileHeader"),
      ([header, start, start], 3, "unexpected BatchHeader"),
      ([header, entry], 2, "outside of any BatchHeader"),
      ([header, start, add], 3, "must immediately follow"),
      ([header, end_batch], 2, "without matching BatchHeader"),
      ([header, start, entry, end_file], 4, "before closing active batch"),
      ([header, start, entry], 3, "unterminated batch"),
      ([header, start, entry, end_batch], 4, "missing FileControl"),
      ([header, start, entry, end_batch, pad], 5, "padding line encountered"),
      ([header, end_file, pad, start], 4, "unexpected record after FileControl"),
      ([header, @spec.repeat_char('2', 94)], 2, "unknown NACHA record type"),
      ([header, "", start], 2, "got 0"),
    ] {
    expect_record_error(lines, row, 1, reason)
  }
}

///|
fn damage_column(line : String, col : Int32) -> String {
  @spec.slice_field(line, 0, col - 1) + "X" + @spec.slice_field(line, col, 94)
}

///|
test "reader dispatch preserves each layout's amount and total error coordinates" {
  let (adv, _) = adv_trace_fixture()
  let ppd = @codec.parse(sample_ppd_ach()).unwrap()
  let iat = @codec.parse(sample_iat_ach()).unwrap()
  for
    (file, amount, batch_credit, file_credit) in [
      (ppd, 30, 33, 44),
      (iat, 30, 33, 44),
      (adv, 28, 41, 52),
    ] {
    let batch = file.batches[0]
    let header = file.header.to_line()
    let start = batch.header.to_line()
    let entry = batch.entries[0].detail.to_line()
    let end_batch = batch.control.to_line()
    let end_file = file.control.to_line()
    expect_record_error(
      [header, damage_column(start, 4)],
      2,
      2,
      "ServiceClassCode",
    )
    expect_record_error(
      [header, start, damage_column(entry, 39)],
      3,
      amount,
      "Amount",
    )
    expect_record_error(
      [header, start, entry, damage_column(end_batch, batch_credit)],
      4,
      batch_credit,
      "TotalCredit",
    )
    expect_record_error(
      [header, start, entry, end_batch, damage_column(end_file, file_credit)],
      5,
      file_credit,
      "TotalCredit",
    )
  }
  let batch = ppd.batches[0]
  let entry = batch.entries[0]
  expect_record_error(
    [
      ppd.header.to_line(),
      batch.header.to_line(),
      entry.detail.to_line(),
      damage_column(entry.addenda[0].to_line(), 94),
    ],
    4,
    88,
    "EntryDetailSequence",
  )
}

///|
fn expect_decode_error(input : String, reason : String) -> Unit raise {
  match @codec.from_json(input) {
    Err(e) => {
      assert_eq(e.pos, @spec.Pos::new(1, 1))
      assert_true(e.message.contains("JSON decode error"))
      assert_true(e.message.contains(reason))
    }
    Ok(_) => fail("JSON decoder accepted \{input}")
  }
}

///|
test "JSON rejects missing containers and attributes each nested type error to its field" {
  for
    (input, reason) in [
      ("{", "invalid JSON syntax"),
      ("[]", "expected JSON object for root"),
      ("{}", "missing 'file_header'"),
      ("{\"file_header\":null}", "object for file_header"),
      ("{\"file_header\":{}}", "missing 'batches'"),
      ("{\"file_header\":{},\"batches\":{}}", "array for batches"),
      (
        "{\"file_header\":{},\"batches\":[],\"file_control\":1}", "object for file_control",
      ),
    ] {
    expect_decode_error(input, reason)
  }
  for
    (batch, reason) in [
      ("null", "object for batch[1]"),
      ("{\"sec_code\":\"IAT\",\"kind\":\"standard\"}", "batches[1].kind"),
      ("{\"entries\":true}", "array for batch[1].entries"),
      ("{\"entries\":[null]}", "object for batch[1].entries[0]"),
      ("{\"control\":[]}", "object for batch[1].control"),
      ("{\"control\":{\"kind\":\"adv\"}}", "batches[1].control.kind"),
    ] {
    expect_decode_error(
      "{\"file_header\":{},\"batches\":[{},\{batch}]}",
      reason,
    )
  }
  for
    (addenda, reason) in [
      ("{}", "array for addenda"),
      ("[false]", "object for addenda"),
      ("[{}]", "missing string field 'type_code'"),
      ("[{\"type_code\":5}]", "missing string field 'type_code'"),
      ("[{\"type_code\":\"03\"}]", "unsupported addenda type_code '03'"),
    ] {
    let input = amount_json("PPD", "\"amount\":5,\"addenda\":\{addenda}")
    expect_decode_error(input, reason)
  }
}

///|
test "audit JSON escapes diagnostics, keeps issue order, and excludes warnings from error count" {
  let ppd = @codec.parse(sample_ppd_ach()).unwrap()
  let iat = @codec.parse(sample_iat_ach()).unwrap()
  let file = @codec.merge_files([ppd, iat]).unwrap()
  let warning = @record.ValidationIssue::warning(
    "W01", 2, 4, "name", "check \"quoted\" value",
  )
  let error = @record.ValidationIssue::error(
    "E01", 3, 30, "amount", "first\nsecond\\end",
  )
  let summary = @json.parse(@codec.summary_json(file, [warning, error]))
  let expected : Json = {
    "valid": false,
    "error_count": 1,
    "warning_count": 1,
    "batch_count": 2,
    "entry_count": 2,
    "addenda_count": 10,
    "block_count": 2,
    "entry_hash": 4200004,
    "total_debit_cents": 0,
    "total_credit_cents": 100000,
    "sec_codes": ["PPD", "IAT"],
    "issues": [
      {
        "code": "W01",
        "severity": "warning",
        "line": 2,
        "field": "name",
        "message": "check \"quoted\" value",
      },
      {
        "code": "E01",
        "severity": "error",
        "line": 3,
        "field": "amount",
        "message": "first\nsecond\\end",
      },
    ],
  }
  assert_eq(summary, expected)
  let warnings_only = @json.parse(@codec.summary_json(file, [warning]))
  assert_true(
    warnings_only is { "valid": true, "error_count": 0, "warning_count": 1, .. },
  )
}
