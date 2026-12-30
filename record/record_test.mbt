///|
test "FileHeader and FileControl parse and round-trip exact 94 bytes" {
  let hdr_line = "101 021000021 0110000152612221430A094101JPMORGAN CHASE         FEDERAL RESERVE        REF00001"
  assert_eq(hdr_line.length(), 94)
  let hdr = @record.parse_file_header(hdr_line, 1).unwrap()
  assert_eq(hdr.priority_code, "01")
  assert_eq(hdr.immediate_destination, " 021000021")
  assert_eq(hdr.immediate_origin, " 011000015")
  assert_eq(hdr.file_creation_date, "261222")
  assert_eq(hdr.file_creation_time, "1430")
  assert_eq(hdr.file_id_modifier, "A")
  assert_eq(hdr.to_line(), hdr_line)

  let ctl_line = "9000001000001000000020002100002000000000000000000050000                                       "
  assert_eq(ctl_line.length(), 94)
  let ctl = @record.parse_file_control(ctl_line, 6).unwrap()
  assert_eq(ctl.batch_count, 1)
  assert_eq(ctl.block_count, 1)
  assert_eq(ctl.entry_addenda_count, 2)
  assert_eq(ctl.entry_hash, 2100002L)
  assert_eq(ctl.total_debit, 0L)
  assert_eq(ctl.total_credit, 50000L)
  assert_eq(ctl.to_line(), ctl_line)
}

///|
test "BatchHeader, IatBatchHeader, BatchControl, and EntryDetail round-trip exact 94 bytes" {
  let bh_line = "5220ACME CORP                           1234567890PPDPAYROLL   261222261223   1011000010000001"
  assert_eq(bh_line.length(), 94)
  let bh = @record.parse_batch_header(bh_line, 2).unwrap()
  assert_eq(bh.service_class_code, 220)
  assert_eq(bh.sec_code, "PPD")
  assert_eq(bh.batch_number, 1)
  assert_eq(bh.to_line(), bh_line)

  let iat_bh_line = "5220                FF 000000000000000US1234567890IATPAYROLL   USDUSD261223   1011000010000002"
  assert_eq(iat_bh_line.length(), 94)
  let iat_bh = @record.parse_iat_batch_header(iat_bh_line, 2).unwrap()
  assert_eq(iat_bh.foreign_exchange_indicator, "FF")
  assert_eq(iat_bh.iso_destination_country, "US")
  assert_eq(iat_bh.to_line(), iat_bh_line)

  let ed_line = "622021000021123456789012345670000050000EMP0001        JANE DOE                1011000010000001"
  assert_eq(ed_line.length(), 94)
  let ed = @record.parse_entry_detail(ed_line, 3).unwrap()
  assert_eq(ed.transaction_code, 22)
  assert_eq(ed.rdfi_identification, "02100002")
  assert_eq(ed.check_digit, "1")
  assert_eq(ed.amount, 50000L)
  assert_eq(ed.addenda_indicator, 1)
  assert_eq(ed.to_line(), ed_line)

  let bc_line = "822000000200021000020000000000000000000500001234567890                         011000010000001"
  assert_eq(bc_line.length(), 94)
  let bc = @record.parse_batch_control(bc_line, 5).unwrap()
  assert_eq(bc.entry_addenda_count, 2)
  assert_eq(bc.total_credit, 50000L)
  assert_eq(bc.to_line(), bc_line)
}

///|
test "Addenda02, Addenda05, Addenda10-18, Addenda98, and Addenda99 round-trip exact 94 bytes" {
  let a05_line = "705INVOICE 2026-12-001                                                             00010000001"
  assert_eq(a05_line.length(), 94)
  let a05 = @record.parse_addenda(a05_line, 4).unwrap()
  assert_eq(a05.type_code(), "05")
  assert_eq(a05.to_line(), a05_line)

  let a02_line = "702REF0001RF2TERM01SER0011222AUTH0127 CHAR TERMINAL LOCATION  SAN FRANCISCO  CA011000010000001"
  assert_eq(a02_line.length(), 94)
  let a02 = @record.parse_addenda(a02_line, 4).unwrap()
  assert_eq(a02.type_code(), "02")
  assert_eq(a02.to_line(), a02_line)

  let a98_line = "798C01011000010000001      021000029876543210                                  021000020000001"
  assert_eq(a98_line.length(), 94)
  let a98 = @record.parse_addenda(a98_line, 4).unwrap()
  assert_eq(a98.type_code(), "98")
  assert_eq(a98.to_line(), a98_line)

  let a99_line = "799R01011000010000001      02100002INSUFFICIENT FUNDS                          021000020000001"
  assert_eq(a99_line.length(), 94)
  let a99 = @record.parse_addenda(a99_line, 4).unwrap()
  assert_eq(a99.type_code(), "99")
  assert_eq(a99.to_line(), a99_line)

  let a10_line = "710ANN000000000000050000FOREIGN-TRACE-0001    JANE DOE                                 0000001"
  assert_eq(a10_line.length(), 94)
  let a10 = @record.parse_addenda(a10_line, 4).unwrap()
  assert_eq(a10.type_code(), "10")
  assert_eq(a10.to_line(), a10_line)

  let a18_line = "718CORRESPONDENT BANK                 01BANKID1234                        US       00010000001"
  assert_eq(a18_line.length(), 94)
  let a18 = @record.parse_addenda(a18_line, 4).unwrap()
  assert_eq(a18.type_code(), "18")
  assert_eq(a18.to_line(), a18_line)
}

///|
test "IAT EntryDetail, ADV EntryDetail/BatchControl/FileControl, and Addenda11-17 round-trip 94 bytes" {
  let iat_ed_line = "6220210000210007             0000050000GB29NWBK60161331926819               1 1011000010000001"
  assert_eq(iat_ed_line.length(), 94)
  let iat_ed = @record.parse_iat_entry_detail(iat_ed_line, 3).unwrap()
  assert_eq(iat_ed.addenda_records_count, 7)
  assert_eq(iat_ed.amount, 50000L)
  assert_eq(iat_ed.to_line(), iat_ed_line)

  let adv_ed_line = "681021000021ACCT00000000001000000050000021000021FILE1AJANE DOE                0011000013560001"
  assert_eq(adv_ed_line.length(), 94)
  let adv_ed = @record.parse_adv_entry_detail(adv_ed_line, 3).unwrap()
  assert_eq(adv_ed.transaction_code, 81)
  assert_eq(adv_ed.amount, 50000L)
  assert_eq(adv_ed.to_line(), adv_ed_line)

  let adv_bc_line = "828000000100021000020000000000000000000000000000000000050000OPERATOR DATA      011000010000001"
  assert_eq(adv_bc_line.length(), 94)
  let adv_bc = @record.parse_adv_batch_control(adv_bc_line, 4).unwrap()
  assert_eq(adv_bc.total_credit, 50000L)
  assert_eq(adv_bc.to_line(), adv_bc_line)

  let adv_fc_line = "90000010000010000000100021000020000000000000000000000000000000000050000                       "
  assert_eq(adv_fc_line.length(), 94)
  let adv_fc = @record.parse_adv_file_control(adv_fc_line, 5).unwrap()
  assert_eq(adv_fc.total_credit, 50000L)
  assert_eq(adv_fc.to_line(), adv_fc_line)

  let a11_line = "711ACME ORIGINATOR                    100 MAIN STREET                                  0000001"
  let a12_line = "712NEW YORK*NY\\                       US*10001\\                                        0000001"
  let a13_line = "713CHASE BANK USA                     01021000021                         US           0000001"
  let a14_line = "714BARCLAYS LONDON                    02BARCGB22                          GB           0000001"
  let a15_line = "715REC0001        10 DOWNING STREET                                                    0000001"
  let a16_line = "716LONDON*LDN\\                        GB*SW1A2AA\\                                      0000001"
  let a17_line = "717REMITTANCE REF 2026-12                                                          00010000001"
  for
    line in [
      a11_line, a12_line, a13_line, a14_line, a15_line, a16_line, a17_line,
    ] {
    assert_eq(line.length(), 94)
    let parsed = @record.parse_addenda(line, 4).unwrap()
    assert_eq(parsed.to_line(), line)
  }
}

///|
test "Addenda99 Dishonored/Contested and Addenda98 Refused COR secondary parsers" {
  // Dishonored Return (R68): orig_settle=355, ret_trace=021000020000099, ret_settle=356, ret_reason=01
  let dishonored_line = "799R68011000010000001      0210000235502100002000009935601                     011000010000002"
  assert_eq(dishonored_line.length(), 94)
  match @record.parse_addenda(dishonored_line, 4).unwrap() {
    @record.Addenda::A99(a) => {
      let info = a.parse_dishonored().unwrap()
      assert_eq(info.return_code, "R68")
      assert_eq(info.original_settlement_date, "355")
      assert_eq(info.return_trace_number, "021000020000099")
      assert_eq(info.return_settlement_date, "356")
      assert_eq(info.return_reason_code, "01")
      assert_eq(a.parse_contested(), None)
    }
    _ => assert_true(false)
  }

  // Contested Dishonored Return (R73): orig=355, ret=021000020000099, ret_settle=356, ret_rsn=01,
  // dishonored_trace=011000010000002, dishonored_settle=357, dishonored_rsn=68
  let contested_line = "799R73011000010000001      021000023550210000200000993560101100001000000235768 021000020000003"
  assert_eq(contested_line.length(), 94)
  match @record.parse_addenda(contested_line, 4).unwrap() {
    @record.Addenda::A99(a) => {
      let info = a.parse_contested().unwrap()
      assert_eq(info.return_code, "R73")
      assert_eq(info.original_settlement_date, "355")
      assert_eq(info.return_trace_number, "021000020000099")
      assert_eq(info.return_settlement_date, "356")
      assert_eq(info.return_reason_code, "01")
      assert_eq(info.dishonored_return_trace, "011000010000002")
      assert_eq(info.dishonored_return_settlement_date, "357")
      assert_eq(info.dishonored_return_reason_code, "68")
    }
    _ => assert_true(false)
  }

  // Refused COR (C62): orig_change=C01, cor_trace_seq=0000009
  let refused_line = "798C62011000010000001      021000029876543210                   C010000009     011000010000004"
  assert_eq(refused_line.length(), 94)
  match @record.parse_addenda(refused_line, 4).unwrap() {
    @record.Addenda::A98(a) => {
      let info = a.parse_refused_cor().unwrap()
      assert_eq(info.refused_change_code, "C62")
      assert_eq(info.original_change_code, "C01")
      assert_eq(info.cor_trace_sequence_number, "0000009")
    }
    _ => assert_true(false)
  }
}
