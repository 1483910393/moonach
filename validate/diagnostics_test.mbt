///|
/// Apply a single fixed-width field change using 1-based ACH coordinates.
fn change_field(
  raw : String,
  line : Int32,
  col : Int32,
  value : String,
) -> String {
  let rows = raw.split("\n").map(fn(row) { row.to_owned() }).to_array()
  let row = rows[line - 1]
  rows[line - 1] = @spec.slice_field(row, 0, col - 1) +
    value +
    @spec.slice_field(row, col - 1 + value.length(), @spec.record_length)
  rows.join("\n")
}

///|
/// Check the public diagnostic contract even when one edit affects several rules.
fn expect_issue(
  file : @record.AchFile,
  code : String,
  field : String,
  line : Int32,
  col : Int32,
  severity~ : @record.Severity = @record.Severity::Error,
) -> Unit raise {
  let issues = @validate.validate(file)
  for issue in issues {
    if issue.code == code &&
      issue.field == field &&
      issue.pos.line == line &&
      issue.pos.col == col &&
      issue.severity == severity {
      return
    }
  }
  let found = issues
    .map(fn(i) { "\{i.code} \{i.field} at \{i.pos.to_string()}" })
    .join(", ")
  fail(
    "Expected \{code} \{field} at line \{line}, col \{col}. Found [\{found}]",
  )
}

///|
fn check_edits(
  raw : String,
  cases : Array[(Int32, Int32, String, String, String)],
) -> Unit raise {
  assert_eq(@validate.validate(@codec.parse(raw).unwrap()).length(), 0)
  for item in cases {
    let (line, col, replacement, code, field) = item
    let changed = change_field(raw, line, col, replacement)
    expect_issue(@codec.parse(changed).unwrap(), code, field, line, col)
  }
}

///|
test "file header constants, identification and time diagnostics" {
  let raw = valid_ppd_ach()
  check_edits(raw, [
    (1, 2, "99", "ACH001", "priority_code"),
    (1, 35, "080", "ACH002", "format_constants"),
    (1, 4, " 021000029", "ACH003", "immediate_destination"),
    (1, 14, " 011000019", "ACH004", "immediate_origin"),
    (1, 14, "123456789X", "ACH004", "immediate_origin"),
    (1, 14, "          ", "ACH004", "immediate_origin"),
    (1, 30, "2400", "ACH005", "file_creation_time"),
    (1, 30, "2360", "ACH005", "file_creation_time"),
    (1, 30, "1X00", "ACH005", "file_creation_time"),
    (1, 34, "a", "ACH006", "file_id_modifier"),
  ])
  for time in ["0000", "2359", "    "] {
    let changed = change_field(raw, 1, 14, "1234567890")
    let file = @codec.parse(change_field(changed, 1, 30, time + "9")).unwrap()
    assert_eq(@validate.validate(file).length(), 0)
  }
  let file = @codec.parse(raw).unwrap()
  let header = { ..file.header, file_id_modifier: "AB", }
  expect_issue({ ..file, header, }, "ACH006", "file_id_modifier", 1, 34)
}

///|
test "batch and file controls identify the exact disagreeing field" {
  let raw = valid_ppd_ach()
  check_edits(raw, [
    (2, 2, "999", "ACH020", "service_class_code"),
    (2, 51, "ZZZ", "ACH021", "sec_code"),
    (2, 80, "X", "ACH022", "odfi_identification"),
    (2, 88, "0000000", "ACH023", "batch_number"),
    (5, 2, "225", "ACH020", "service_class_code"),
    (5, 5, "000001", "ACH025", "entry_addenda_count"),
    (5, 11, "0000000000", "ACH026", "entry_hash"),
    (5, 21, "1", "ACH027", "totals"),
    (5, 45, "X", "ACH028", "company_identification"),
    (5, 80, "9", "ACH022", "odfi_identification"),
    (5, 88, "0000002", "ACH023", "batch_number"),
    (6, 2, "000002", "ACH010", "batch_count"),
    (6, 8, "000002", "ACH014", "block_count"),
    (6, 14, "00000003", "ACH011", "entry_addenda_count"),
    (6, 22, "0000000000", "ACH012", "entry_hash"),
    (6, 32, "1", "ACH013", "totals"),
  ])
  let overpadded = @codec.parse(raw + @spec.padding_line() + "\n").unwrap()
  expect_issue(overpadded, "ACH015", "blocking_padding", 6, 1)
  let adv = @codec.parse(valid_adv_ach()).unwrap()
  let file = @codec.parse(raw).unwrap()
  expect_issue(
    { ..file, control: adv.control, },
    "ACH017",
    "file_control",
    5,
    1,
  )
}

///|
test "duplicate batches, empty batches and duplicate entry traces survive control repair" {
  let file = @codec.parse(valid_ppd_ach()).unwrap()
  let first = file.batches[0]
  let duplicate = @codec.recompute_controls({ ..file, batches: [first, first], })
  let parsed = @codec.parse(@codec.serialize(duplicate)).unwrap()
  expect_issue(parsed, "ACH023", "batch_number", 6, 88)
  let empty = { ..first, entries: [], }
  let empty_file = @codec.recompute_controls({ ..file, batches: [empty], })
  expect_issue(empty_file, "ACH024", "entries", 2, 1)
  let entry = first.entries[0]
  let batch = { ..first, entries: [entry, entry], }
  let repeated = @codec.recompute_controls({ ..file, batches: [batch], })
  let reparsed = @codec.parse(@codec.serialize(repeated)).unwrap()
  expect_issue(reparsed, "ACH035", "trace_number", 5, 80)
}

///|
test "entry direction, routing, amount, trace and addenda sequence diagnostics" {
  check_edits(valid_ppd_ach(), [
    (3, 2, "99", "ACH030", "transaction_code"),
    (3, 2, "27", "ACH031", "transaction_code"),
    (3, 2, "81", "ACH031", "transaction_code"),
    (3, 2, "24", "ACH042", "transaction_code"),
    (3, 4, "A", "ACH032", "rdfi_routing"),
    (3, 79, "0", "ACH034", "addenda_indicator"),
    (3, 80, "X", "ACH035", "trace_number"),
    (4, 84, "0002", "ACH049", "sequence_number"),
    (4, 88, "0000002", "ACH049", "entry_detail_sequence"),
  ])
  let prenote = @codec.parse(change_field(valid_ppd_ach(), 3, 2, "23")).unwrap()
  expect_issue(prenote, "ACH033", "amount", 3, 30)
}

///|
test "ADV checks operator identity, advice routing, date and sequence independently" {
  let raw = valid_adv_ach()
  check_edits(raw, [
    (2, 2, "220", "ACH046", "service_class_code"),
    (2, 79, "1", "ACH029", "originator_status_code"),
    (3, 2, "22", "ACH031", "transaction_code"),
    (3, 40, "021000029", "ACH046", "advice_routing_number"),
    (3, 80, "X", "ACH046", "ach_operator_routing"),
    (3, 88, "367", "ACH046", "julian_day"),
    (3, 91, "0000", "ACH046", "sequence_number"),
    (3, 91, "ABCD", "ACH046", "sequence_number"),
  ])
  for suffix in ["0010001", "3669999"] {
    let file = @codec.parse(change_field(raw, 3, 88, suffix)).unwrap()
    assert_eq(@validate.validate(file).length(), 0)
  }
  let file = @codec.parse(raw).unwrap()
  let ppd = @codec.parse(valid_ppd_ach()).unwrap()
  file.batches[0].entries[0].addenda.push(ppd.batches[0].entries[0].addenda[0])
  expect_issue(file, "ACH046", "addenda", 3, 79)
}
