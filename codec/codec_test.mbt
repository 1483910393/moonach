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
