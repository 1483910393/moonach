///|
/// Run the real dispatcher with virtual paths and captured output.
fn run_cli(
  args : ArrayView[String],
  files~ : Map[String, String] = Map([]),
  dirs~ : Map[String, Array[String]] = Map([]),
) -> (Int32, Array[String]) {
  let lines : Array[String] = []
  let cli : Cli = {
    read_text: path => {
      match files.get(path) {
        Some(data) => data
        None => fail("missing file \{path}")
      }
    },
    read_dir: path => {
      match dirs.get(path) {
        Some(names) => names
        None => fail("missing directory \{path}")
      }
    },
    write_line: line => lines.push(line),
  }
  let status = cli.run(args)
  (status, lines)
}

///|
fn sample_ach() -> String {
  let batch = @moonach.BatchBuilder::new(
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
      amount=12345L,
      individual_name="JANE DOE",
    )
    .build()
  let file = @moonach.FileBuilder::new(
      immediate_destination=" 021000021",
      immediate_origin=" 011000015",
      file_creation_date="261222",
    )
    .add_batch(batch)
    .build()
  @moonach.serialize(file)
}

///|
test "help, usage errors and failed reads return distinct statuses" {
  let (status, help) = run_cli(["--help"])
  assert_eq(status, 0)
  assert_true(help[0].has_prefix("MoonACH CLI v"))
  assert_eq(run_cli(["-h"]), (0, help))
  assert_eq(run_cli(["help"]), (0, help))
  assert_eq(run_cli(["validate"]), (2, help))
  assert_eq(run_cli(["unknown"]), (2, help))
  assert_eq(
    run_cli(["merge", "a"]),
    (2, ["merge requires at least two ACH file paths"]),
  )
  let (missing, errors) = run_cli(["inspect", "absent"])
  assert_eq(missing, 1)
  assert_true(errors[0].has_prefix("moonach: "))
}

///|
test "validate selects the default example and distinguishes warnings from errors" {
  let files = { "examples/payroll_ppd.ach": sample_ach() }
  let (status, report) = run_cli([], files~)
  assert_eq(status, 0)
  assert_eq(
    run_cli(["validate", "examples/payroll_ppd.ach"], files~),
    (0, report),
  )
  assert_true(report[0].contains("\"total_credit_cents\": 12345"))
  let warning = @record.ValidationIssue::warning(
    "ACH040", 3, 77, "payment_type_code", "warning",
  )
  let error = @record.ValidationIssue::error(
    "ACH035", 3, 80, "trace_number", "duplicate",
  )
  assert_false(has_errors([warning]))
  assert_true(has_errors([warning, error]))
  let invalid = sample_ach().replace_all(old="261223", new="260231")
  let (failure, output) = run_cli(["validate", "bad"], files={ "bad": invalid })
  assert_eq(failure, 1)
  assert_true(output[0].contains("ACH007"))
}

///|
test "inspect, from-json, format and merge preserve 94-character output records" {
  let raw = sample_ach()
  let files = { "a": raw }
  let (status, json) = run_cli(["inspect", "a"], files~)
  assert_eq(status, 0)
  let (rebuilt, records) = run_cli(["from-json", "b"], files={ "b": json[0] })
  assert_eq(rebuilt, 0)
  assert_eq(records.join("\n") + "\n", raw)
  assert_eq(run_cli(["format", "a"], files~), (0, records))
  let (merged, lines) = run_cli(["merge", "a", "a"], files~)
  assert_eq(merged, 0)
  for line in lines {
    assert_eq(line.length(), 94)
  }
  let file = @moonach.parse(lines.join("\n")).unwrap()
  assert_eq(file.control.batch_count(), 2)
  assert_eq(file.control.total_credit(), 24690L)
}

///|
test "malformed inputs produce only diagnostics and no partial ACH output" {
  let files = { "a": sample_ach(), "bad": "!" }
  let (status, output) = run_cli(["validate", "bad"], files~)
  assert_eq(status, 1)
  assert_true(output[0].has_prefix("{\"valid\": false, \"parse_error\": "))
  for command in ["inspect", "format", "from-json"] {
    let (code, lines) = run_cli([command, "bad"], files~)
    assert_eq(code, 1)
    assert_eq(lines.length(), 1)
    assert_true(lines[0].contains("error: "))
  }
  let (merge, report) = run_cli(["merge", "a", "bad"], files~)
  assert_eq(merge, 1)
  assert_true(report[0].has_prefix("parse error in bad: "))
  let invalid = sample_ach().replace_all(old="261223", new="260231")
  let broken = @moonach.to_json(@moonach.parse(invalid).unwrap())
  let (from_json, diagnostic) = run_cli(["from-json", "x"], files={
    "x": broken,
  })
  assert_eq(from_json, 1)
  assert_eq(diagnostic.length(), 1)
  assert_true(diagnostic[0].contains("ACH007"))
}

///|
test "corpus commands filter and sort paths, verify round trips and report unexpected acceptance" {
  let raw = sample_ach()
  let invalid = raw.replace_all(old="261223", new="260231")
  let dirs = {
    "v": ["z.ach", "ignore.txt", "a.ach"],
    "i": ["broken.ach", "invalid.ach"],
  }
  let files = {
    "v/z.ach": raw,
    "v/a.ach": raw,
    "i/broken.ach": "!",
    "i/invalid.ach": invalid,
  }
  let fingerprint = "|batches=1|blocks=1|count=1|hash=2100002|debit=0|credit=12345|secs=PPD"
  assert_eq(
    run_cli(["corpus-fingerprint", "v"], files~, dirs~),
    (0, ["a.ach" + fingerprint, "z.ach" + fingerprint]),
  )
  assert_eq(
    run_cli(["corpus-check", "v", "i"], files~, dirs~),
    (0, ["MoonACH corpus: 2 valid passed, 2 invalid rejected, 0 failures"]),
  )
  let (status, failures) = run_cli(["corpus-check", "i", "v"], files~, dirs~)
  assert_eq(status, 1)
  assert_true(failures[0].has_prefix("FAIL (valid broken.ach parse error)"))
  assert_true(failures[1].contains("ACH007"))
  assert_eq(failures[2], "FAIL (invalid a.ach unexpectedly accepted)")
  assert_eq(
    failures[4],
    "MoonACH corpus: 0 valid passed, 0 invalid rejected, 4 failures",
  )
  let (failed, errors) = run_cli(["corpus-fingerprint", "i"], files~, dirs~)
  assert_eq(failed, 1)
  assert_eq(errors.length(), 1)
  assert_true(errors[0].has_prefix("FAIL broken.ach: "))
}

///|
test "merge rejects an overflowing combined credit without emitting a partial file" {
  let raw = sample_ach().replace_all(old="0000012345", new="9999999999")
  let args = ["merge"]
  for _ in 0..<101 {
    args.push("high.ach")
  }
  let (status, output) = run_cli(args[:], files={ "high.ach": raw })
  assert_eq(status, 1)
  assert_eq(output.length(), 1)
  assert_true(output[0].has_prefix("merge error: "))
}

///|
test "corpus fingerprints sort SEC codes by batch number even for reversed batches" {
  let raw = sample_ach()
  let files = { "a": raw, "b": raw.replace_all(old="PPD", new="CCD") }
  let (status, lines) = run_cli(["merge", "a", "b"], files~)
  assert_eq(status, 0)
  let file = @moonach.parse(lines.join("\n")).unwrap()
  let reversed = @moonach.serialize({
    ..file,
    batches: [file.batches[1], file.batches[0]],
  })
  let (code, output) = run_cli(
    ["corpus-fingerprint", "v"],
    files={ "v/multi.ach": reversed },
    dirs={ "v": ["multi.ach"] },
  )
  assert_eq(code, 0)
  assert_true(output[0].has_suffix("|secs=PPD,CCD"))
}
