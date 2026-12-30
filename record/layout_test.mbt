///|
/// Positions below use inclusive one-based columns. Start with a syntactically
/// valid zero-filled record so one corruption cannot mask a second one.
fn[T] check_layout(
  parse : (String, Int32) -> Result[T, @record.ParseError],
  prefix : String,
  numeric_fields : Array[(Int32, Int32, String)],
) -> Unit raise {
  let line = prefix + @spec.repeat_char('0', 94 - prefix.length())
  let row = 37
  assert_true(parse(line, row) is Ok(_))
  for
    (invalid, reason) in [
      (@spec.slice_field(line, 0, 93), "94 characters"),
      (line + " ", "94 characters"),
      ("X" + @spec.slice_field(line, 1, 94), "record type"),
    ] {
    match parse(invalid, row) {
      Ok(_) =>
        fail(
          "accepted malformed record \{prefix} with \{invalid.length()} columns",
        )
      Err(e) => {
        assert_eq(e.pos, @spec.Pos::new(row, 1))
        assert_true(e.message.contains(reason))
      }
    }
  }
  for (first, last, field) in numeric_fields {
    let edges = if first == last { [first] } else { [first, last] }
    for col in edges {
      let invalid = @spec.slice_field(line, 0, col - 1) +
        "X" +
        @spec.slice_field(line, col, 94)
      match parse(invalid, row) {
        Ok(_) =>
          fail("accepted invalid \{field} in record \{prefix} at column \{col}")
        Err(e) => {
          assert_eq(e.pos, @spec.Pos::new(row, first))
          assert_true(e.message.contains(field))
        }
      }
    }
  }
}

///|
test "file controls locate adjacent numeric fields for standard and 20-digit ADV totals" {
  check_layout(@record.parse_file_header, "1", [])
  let common = [
    (2, 7, "BatchCount"),
    (8, 13, "BlockCount"),
    (14, 21, "EntryAddendaCount"),
    (22, 31, "EntryHash"),
  ]
  check_layout(
    @record.parse_file_control,
    "9",
    [..common, (32, 43, "TotalDebit"), (44, 55, "TotalCredit")],
  )
  check_layout(
    @record.parse_adv_file_control,
    "9",
    [..common, (32, 51, "TotalDebit"), (52, 71, "TotalCredit")],
  )
}

///|
test "batch headers and controls report the start of a damaged numeric field" {
  let header = [(2, 4, "ServiceClassCode"), (88, 94, "BatchNumber")]
  check_layout(@record.parse_batch_header, "5", header)
  check_layout(@record.parse_iat_batch_header, "5", header)
  let common = [..header, (5, 10, "EntryAddendaCount"), (11, 20, "EntryHash")]
  check_layout(
    @record.parse_batch_control,
    "8",
    [..common, (21, 32, "TotalDebit"), (33, 44, "TotalCredit")],
  )
  check_layout(
    @record.parse_adv_batch_control,
    "8",
    [..common, (21, 40, "TotalDebit"), (41, 60, "TotalCredit")],
  )
}

///|
test "entry amount and addenda count positions depend on the selected layout" {
  let common = [(2, 3, "TransactionCode"), (79, 79, "AddendaIndicator")]
  check_layout(@record.parse_entry_detail, "6", [..common, (30, 39, "Amount")])
  check_layout(
    @record.parse_iat_entry_detail,
    "6",
    [..common, (13, 16, "AddendaRecords"), (30, 39, "Amount")],
  )
  check_layout(
    @record.parse_adv_entry_detail,
    "6",
    [..common, (28, 39, "Amount")],
  )
}

///|
test "all addenda retain their line numbers and check layout-specific numeric fields" {
  for
    index, code in [
      "02", "05", "10", "11", "12", "13", "14", "15", "16", "17", "18", "98", "99",
    ] {
    let line = "7" + code + @spec.repeat_char('0', 91)
    let parsed = @record.parse_addenda(line, index + 4).unwrap()
    assert_eq(parsed.type_code(), code)
    assert_eq(parsed.line_num(), index + 4)
    assert_eq(parsed.to_line(), line)
    let seq = (88, 94, "EntryDetailSequence")
    let fields = match code {
      "02" | "98" | "99" => []
      "05" | "17" | "18" => [(84, 87, "SequenceNumber"), seq]
      "10" => [(7, 24, "ForeignPaymentAmount"), seq]
      _ => [seq]
    }
    check_layout(@record.parse_addenda, "7" + code, fields)
  }
  let unknown = "703" + @spec.repeat_char(' ', 91)
  assert_eq(
    @record.parse_addenda(unknown, 11),
    Err(@record.ParseError::new(11, 2, "unsupported Addenda type code '03'")),
  )
}
