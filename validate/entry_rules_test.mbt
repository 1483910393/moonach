///|
/// Generate a single standard entry with matching totals and real line numbers.
fn standard_entry(
  sec : String,
  service~ : Int32 = 220,
  tx~ : Int32 = 22,
  amount~ : Int64 = 100L,
  addenda~ : Int32 = 0,
  name~ : String = "JANE DOE",
  id~ : String = "CHECK1",
  data~ : String = "",
) -> @record.AchFile {
  let description = match sec {
    "RCK" => "REDEPCHECK"
    "ENR" => "AUTOENROLL"
    _ => "TRANSFER"
  }
  let batch = @codec.BatchBuilder::new(
      service_class_code=service,
      company_name="ACME",
      company_identification="1234567890",
      sec_code=sec,
      company_entry_description=description,
      effective_entry_date="261223",
      originator_status_code=if sec == "DNE" { "2" } else { "1" },
      odfi_identification="01100001",
    )
    .add_entry(
      transaction_code=tx,
      rdfi_routing9="021000021",
      dfi_account_number="1234567",
      amount~,
      identification_number=id,
      individual_name=name,
      discretionary_data=data,
      addenda05=Array::make(addenda, "INFO"),
    )
    .build()
  let file = @codec.FileBuilder::new(
      immediate_destination="021000021",
      immediate_origin="011000015",
      file_creation_date="261222",
    )
    .add_batch(batch)
    .build()
  @codec.parse(@codec.serialize(file)).unwrap()
}

///|
test "restricted SEC classes reject mixed service even with consistent controls" {
  for
    case in [
      ("TEL", "ACH040"),
      ("ARC", "ACH041"),
      ("BOC", "ACH041"),
      ("POP", "ACH041"),
      ("RCK", "ACH041"),
      ("XCK", "ACH041"),
      ("COR", "ACH044"),
      ("ACK", "ACH050"),
      ("ATX", "ACH051"),
      ("CIE", "ACH052"),
      ("DNE", "ACH053"),
      ("ENR", "ACH054"),
      ("TRC", "ACH058"),
      ("TRX", "ACH059"),
    ] {
    let (sec, code) = case
    let file = standard_entry(sec, service=200)
    expect_issue(file, code, "service_class_code", 2, 2)
  }
  let credit = standard_entry("PPD", service=225)
  expect_issue(credit, "ACH031", "transaction_code", 3, 2)
}

///|
test "WEB warns for unfamiliar payment type while TEL treats it as an error" {
  let web = standard_entry("WEB", service=225, tx=27, data="XX")
  expect_issue(
    web,
    "ACH040",
    "payment_type_code",
    3,
    77,
    severity=@record.Severity::Warning,
  )
  let tel = standard_entry("TEL", service=225, tx=27, data="XX", addenda=1)
  expect_issue(tel, "ACH040", "payment_type_code", 3, 77)
  expect_issue(tel, "ACH042", "addenda", 3, 79)
  for sec in ["WEB", "TEL"] {
    for code in ["S", "R"] {
      let file = standard_entry(sec, service=225, tx=27, data=code)
      assert_eq(@validate.validate(file).length(), 0)
    }
  }
  for sec in ["PPD", "CCD", "WEB"] {
    let two = standard_entry(sec, addenda=2)
    expect_issue(two, "ACH042", "addenda", 3, 79)
  }
}

///|
test "check conversion accepts the cap and rejects one cent over" {
  for sec in ["ARC", "BOC", "POP", "RCK", "XCK"] {
    let cap = if sec == "RCK" || sec == "XCK" { 250_000L } else { 2_500_000L }
    let exact = standard_entry(sec, service=225, tx=27, amount=cap)
    assert_eq(@validate.validate(exact).length(), 0)
    let over = standard_entry(sec, service=225, tx=27, amount=cap + 1L)
    expect_issue(over, "ACH041", "amount", 3, 30)
    let bad = standard_entry(sec, service=225, tx=27, id="", addenda=1)
    expect_issue(bad, "ACH041", "check_serial_number", 3, 40)
    expect_issue(bad, "ACH041", "addenda", 3, 79)
  }
  let trc = standard_entry("TRC", service=225, tx=27, id="", addenda=1)
  expect_issue(trc, "ACH058", "check_serial_number", 3, 40)
  expect_issue(trc, "ACH058", "addenda", 3, 79)
}

///|
test "acknowledgments, notices and enrollment enforce zero amounts and transaction classes" {
  for
    case in [
      ("COR", "ACH044"),
      ("ACK", "ACH050"),
      ("ATX", "ACH051"),
      ("DNE", "ACH053"),
      ("ENR", "ACH054"),
    ] {
    let (sec, code) = case
    let file = standard_entry(sec)
    expect_issue(file, code, "transaction_code", 3, 2)
    expect_issue(file, code, "amount", 3, 30)
    if sec == "COR" || sec == "DNE" || sec == "ENR" {
      expect_issue(file, code, "addenda", 3, 79)
    }
  }
  let ack = standard_entry("ACK", tx=24, amount=0L, addenda=2)
  expect_issue(ack, "ACH050", "addenda", 3, 79)
  let cie = standard_entry("CIE", tx=27, addenda=2)
  expect_issue(cie, "ACH052", "transaction_code", 3, 2)
  expect_issue(cie, "ACH052", "addenda", 3, 79)
  for sec in ["DNE", "ENR"] {
    let valid = standard_entry(sec, tx=23, amount=0L, addenda=1)
    assert_eq(@validate.validate(valid).length(), 0)
  }
}

///|
test "CTX, ATX and TRX compare the declared count with the actual payment records" {
  for
    case in [
      ("CTX", 220, 22, "ACH043"),
      ("ATX", 220, 24, "ACH051"),
      ("TRX", 225, 27, "ACH059"),
    ] {
    let (sec, service, tx, code) = case
    let file = standard_entry(
      sec,
      service~,
      tx~,
      amount=0L,
      addenda=2,
      name="0002RECEIVER",
    )
    let raw = @codec.serialize(file)
    check_edits(raw, [
      (3, 55, "0001", code, "number_of_addenda_records"),
      (3, 55, "ABCD", code, "number_of_addenda_records"),
    ])
  }
  let trx = standard_entry("TRX", service=225, tx=27, name="0000")
  expect_issue(trx, "ACH059", "addenda", 3, 79)
}

///|
test "terminal networks require Addenda02 and report their own card and identity rules" {
  let mte = standard_entry("MTE", name="")
  expect_issue(mte, "ACH055", "individual_name", 3, 55)
  for case in [("POS", "ACH056"), ("SHR", "ACH057")] {
    let (sec, code) = case
    let file = standard_entry(sec, data="XX", id="")
    expect_issue(file, code, "card_transaction_type", 3, 77)
    expect_issue(file, code, "addenda", 3, 79)
    if sec == "SHR" {
      expect_issue(file, code, "identification_number", 3, 40)
    }
  }
  let raw = change_field(valid_pos_ach(), 2, 51, "SHR")
  check_edits(raw, [
    (4, 14, "      ", "ACH057", "terminal_id_code"),
    (4, 20, "      ", "ACH057", "transaction_serial"),
    (4, 26, "0A15", "ACH057", "transaction_date"),
    (4, 36, @spec.repeat_char(' ', 27), "ACH057", "terminal_location"),
    (4, 63, @spec.repeat_char(' ', 15), "ACH057", "terminal_city"),
    (4, 78, "ZZ", "ACH057", "terminal_state"),
    (4, 80, "X", "ACH057", "trace_number"),
  ])
}

///|
test "refused COR requires a valid original NOC and seven-digit sequence" {
  check_edits(valid_refused_cor_ach(), [
    (4, 4, "C99", "ACH048", "change_code"),
    (4, 7, "X", "ACH048", "original_trace"),
    (4, 28, "X", "ACH048", "original_dfi"),
    (4, 36, @spec.repeat_char(' ', 29), "ACH048", "corrected_data"),
    (4, 65, "C62", "ACH048", "original_change_code"),
    (4, 68, "000000X", "ACH048", "cor_trace_sequence_number"),
  ])
}

///|
test "dishonored and contested returns validate each nested date, trace and reason" {
  let dishonored = valid_dishonored_ach()
  let contested = change_field(
    change_field(dishonored, 4, 4, "R73"),
    4,
    59,
    "01100001000000235768",
  )
  for raw in [dishonored, contested] {
    check_edits(raw, [
      (4, 4, "R99", "ACH047", "return_code"),
      (4, 7, "X", "ACH047", "original_trace"),
      (4, 28, "X", "ACH047", "original_dfi"),
      (4, 36, "000", "ACH047", "original_settlement_date"),
      (4, 39, "X", "ACH047", "return_trace_number"),
      (4, 54, "367", "ACH047", "return_settlement_date"),
      (4, 57, "99", "ACH047", "return_reason_code"),
    ])
  }
  check_edits(contested, [
    (4, 59, "X", "ACH047", "dishonored_return_trace"),
    (4, 74, "000", "ACH047", "dishonored_return_settlement_date"),
    (4, 77, "01", "ACH047", "dishonored_return_reason_code"),
  ])
}

///|
test "CTX and ATX accept 9999 payment records and reject the next one before writing" {
  for case in [("CTX", 22, "ACH043"), ("ATX", 24, "ACH051")] {
    let (sec, tx, code) = case
    let file = standard_entry(
      sec,
      tx~,
      amount=0L,
      addenda=1,
      name="9999RECEIVER",
    )
    let addenda = file.batches[0].entries[0].addenda
    let first = match addenda[0] {
      @record.Addenda::A05(a) => a
      _ => fail("expected Addenda05 from the standard builder")
    }
    for sequence in 2..<10000 {
      addenda.push(
        A05({ ..first, sequence_number: sequence, line_num: sequence + 3, }),
      )
    }
    let exact = @codec.recompute_controls(file)
    assert_eq(@validate.validate(exact).length(), 0)
    // A five-digit sequence cannot be represented on a four-digit wire field.
    addenda.push(A05({ ..first, sequence_number: 10000, line_num: 10003, }))
    let over = @codec.recompute_controls(file)
    expect_issue(over, code, "addenda", 3, 79)
  }
}
