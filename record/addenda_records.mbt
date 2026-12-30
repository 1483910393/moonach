///|
/// Addenda Type 02: Point-of-Sale / Shared Network / Machine Transfer terminal record.
#derive(Debug, Eq)
pub(all) struct Addenda02 {
  reference_info_1 : String // [3,10) 7 chars
  reference_info_2 : String // [10,13) 3 chars
  terminal_id_code : String // [13,19) 6 chars
  transaction_serial : String // [19,25) 6 chars
  transaction_date : String // [25,29) MMDD
  auth_code_or_exp : String // [29,35) 6 chars
  terminal_location : String // [35,62) 27 chars
  terminal_city : String // [62,77) 15 chars
  terminal_state : String // [77,79) 2 chars
  trace_number : String // [79,94) 15 digits
  line_num : Int32
}

///|
/// Addenda Type 05: Payment-related addenda (PPD, CCD, CTX, WEB, CIE, ENR, DNE, ACK, ATX, TRX).
#derive(Debug, Eq)
pub(all) struct Addenda05 {
  payment_related_info : String // [3,83) 80 chars
  sequence_number : Int32 // [83,87) 4 digits
  entry_detail_sequence : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Addenda Type 10: IAT Transaction Type & Foreign Payment Amount.
#derive(Debug, Eq)
pub(all) struct Addenda10 {
  transaction_type_code : String // [3,6) 3 chars (ANN/BUS/DEP/LOA/MIS/MOR/PEN/RLS/REM/SAL/TAX/TEL/WEB/ARC/BOC/POP/POS/RCK/SHR)
  foreign_payment_amount : Int64 // [6,24) 18 digits
  foreign_trace_number : String // [24,46) 22 chars
  receiving_name : String // [46,81) 35 chars
  reserved : String // [81,87) 6 spaces
  entry_detail_sequence : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Addenda Type 11: IAT Originator Name and Street Address.
#derive(Debug, Eq)
pub(all) struct Addenda11 {
  originator_name : String // [3,38) 35 chars
  originator_street_address : String // [38,73) 35 chars
  reserved : String // [73,87) 14 spaces
  entry_detail_sequence : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Addenda Type 12: IAT Originator City/State and Country/Postal Code.
#derive(Debug, Eq)
pub(all) struct Addenda12 {
  originator_city_state : String // [3,38) 35 chars
  originator_country_postal : String // [38,73) 35 chars
  reserved : String // [73,87) 14 spaces
  entry_detail_sequence : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Addenda Type 13: IAT Originating DFI Identification.
#derive(Debug, Eq)
pub(all) struct Addenda13 {
  odfi_name : String // [3,38) 35 chars
  odfi_id_qualifier : String // [38,40) 2 chars
  odfi_identification : String // [40,74) 34 chars
  odfi_branch_country : String // [74,77) 3 chars
  reserved : String // [77,87) 10 spaces
  entry_detail_sequence : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Addenda Type 14: IAT Receiving DFI Identification.
#derive(Debug, Eq)
pub(all) struct Addenda14 {
  rdfi_name : String // [3,38) 35 chars
  rdfi_id_qualifier : String // [38,40) 2 chars
  rdfi_identification : String // [40,74) 34 chars
  rdfi_branch_country : String // [74,77) 3 chars
  reserved : String // [77,87) 10 spaces
  entry_detail_sequence : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Addenda Type 15: IAT Receiver Identification Number and Street Address.
#derive(Debug, Eq)
pub(all) struct Addenda15 {
  receiver_id_number : String // [3,18) 15 chars
  receiver_street_address : String // [18,53) 35 chars
  reserved : String // [53,87) 34 spaces
  entry_detail_sequence : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Addenda Type 16: IAT Receiver City/State and Country/Postal Code.
#derive(Debug, Eq)
pub(all) struct Addenda16 {
  receiver_city_state : String // [3,38) 35 chars
  receiver_country_postal : String // [38,73) 35 chars
  reserved : String // [73,87) 14 spaces
  entry_detail_sequence : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Addenda Type 17: IAT Remittance Information (optional, up to 2 per entry).
#derive(Debug, Eq)
pub(all) struct Addenda17 {
  payment_related_info : String // [3,83) 80 chars
  sequence_number : Int32 // [83,87) 4 digits
  entry_detail_sequence : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Addenda Type 18: IAT Foreign Correspondent Bank Information (optional, up to 5 per entry).
#derive(Debug, Eq)
pub(all) struct Addenda18 {
  foreign_correspondent_name : String // [3,38) 35 chars
  id_qualifier : String // [38,40) 2 chars
  id_number : String // [40,74) 34 chars
  branch_country : String // [74,77) 3 chars
  reserved : String // [77,83) 6 spaces
  sequence_number : Int32 // [83,87) 4 digits
  entry_detail_sequence : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Addenda Type 98: Notification of Change (COR) / Refused COR.
#derive(Debug, Eq)
pub(all) struct Addenda98 {
  change_code : String // [3,6) C01-C13 / C61-C69
  original_trace : String // [6,21) 15 digits
  reserved1 : String // [21,27) 6 spaces
  original_dfi : String // [27,35) 8 digits
  corrected_data : String // [35,64) 29 chars
  reserved2 : String // [64,79) 15 spaces
  trace_number : String // [79,94) 15 digits
  line_num : Int32
}

///|
/// Addenda Type 99: Return / Dishonored Return / Contested Dishonored Return.
#derive(Debug, Eq)
pub(all) struct Addenda99 {
  return_code : String // [3,6) R01-R85
  original_trace : String // [6,21) 15 digits
  date_of_death : String // [21,27) YYMMDD or 6 spaces
  original_dfi : String // [27,35) 8 digits
  addenda_information : String // [35,79) 44 chars
  trace_number : String // [79,94) 15 digits
  line_num : Int32
}

///|
/// Structured subfields decoded from a Dishonored Return Addenda99 record (R61-R70).
#derive(Debug, Eq)
pub(all) struct DishonoredReturnInfo {
  return_code : String
  original_settlement_date : String // 3-digit Julian day
  return_trace_number : String // 15 digits
  return_settlement_date : String // 3-digit Julian day
  return_reason_code : String // 2 digits (numeric suffix of original return code)
  addenda_info : String // 21 chars
}

///|
/// Structured subfields decoded from a Contested Dishonored Return Addenda99 record (R71-R77).
#derive(Debug, Eq)
pub(all) struct ContestedReturnInfo {
  return_code : String
  original_settlement_date : String // 3-digit Julian day
  return_trace_number : String // 15 digits
  return_settlement_date : String // 3-digit Julian day
  return_reason_code : String // 2 digits
  dishonored_return_trace : String // 15 digits
  dishonored_return_settlement_date : String // 3-digit Julian day
  dishonored_return_reason_code : String // 2 digits
}

///|
/// Structured subfields decoded from a Refused Notification of Change Addenda98 record (C61-C69).
#derive(Debug, Eq)
pub(all) struct RefusedCorInfo {
  refused_change_code : String // C61-C69
  original_change_code : String // C01-C13 (positions 65-67)
  cor_trace_sequence_number : String // 7 digits (positions 68-74)
  corrected_data : String // 29 chars (positions 36-64)
}

///|
/// Decode Dishonored Return structured fields when ReturnCode is R61-R70.
pub fn Addenda99::parse_dishonored(self : Addenda99) -> DishonoredReturnInfo? {
  match @spec.lookup_return_code(self.return_code) {
    Some(info) if info.category == "dishonored_return" => {
      let body = self.addenda_information
      Some({
        return_code: self.return_code,
        original_settlement_date: @spec.slice_field(body, 0, 3),
        return_trace_number: @spec.slice_field(body, 3, 18),
        return_settlement_date: @spec.slice_field(body, 18, 21),
        return_reason_code: @spec.slice_field(body, 21, 23),
        addenda_info: @spec.slice_field(body, 23, 44),
      })
    }
    _ => None
  }
}

///|
/// Decode Contested Dishonored Return structured fields when ReturnCode is R71-R77.
pub fn Addenda99::parse_contested(self : Addenda99) -> ContestedReturnInfo? {
  match @spec.lookup_return_code(self.return_code) {
    Some(info) if info.category == "contested_return" => {
      let body = self.addenda_information
      Some({
        return_code: self.return_code,
        original_settlement_date: @spec.slice_field(body, 0, 3),
        return_trace_number: @spec.slice_field(body, 3, 18),
        return_settlement_date: @spec.slice_field(body, 18, 21),
        return_reason_code: @spec.slice_field(body, 21, 23),
        dishonored_return_trace: @spec.slice_field(body, 23, 38),
        dishonored_return_settlement_date: @spec.slice_field(body, 38, 41),
        dishonored_return_reason_code: @spec.slice_field(body, 41, 43),
      })
    }
    _ => None
  }
}

///|
/// Decode Refused COR structured fields when ChangeCode is C61-C69.
pub fn Addenda98::parse_refused_cor(self : Addenda98) -> RefusedCorInfo? {
  match @spec.lookup_noc_code(self.change_code) {
    Some(info) if info.category == "refused_cor" =>
      Some({
        refused_change_code: self.change_code,
        original_change_code: @spec.slice_field(self.reserved2, 0, 3),
        cor_trace_sequence_number: @spec.slice_field(self.reserved2, 3, 10),
        corrected_data: self.corrected_data,
      })
    _ => None
  }
}

///|
/// Unified Record Type 7 Addenda ADT covering all NACHA Addenda types (02, 05, 10-18, 98, 99).
#derive(Debug, Eq)
pub(all) enum Addenda {
  A02(Addenda02)
  A05(Addenda05)
  A10(Addenda10)
  A11(Addenda11)
  A12(Addenda12)
  A13(Addenda13)
  A14(Addenda14)
  A15(Addenda15)
  A16(Addenda16)
  A17(Addenda17)
  A18(Addenda18)
  A98(Addenda98)
  A99(Addenda99)
}

///|
pub fn Addenda::type_code(self : Addenda) -> String {
  match self {
    A02(_) => "02"
    A05(_) => "05"
    A10(_) => "10"
    A11(_) => "11"
    A12(_) => "12"
    A13(_) => "13"
    A14(_) => "14"
    A15(_) => "15"
    A16(_) => "16"
    A17(_) => "17"
    A18(_) => "18"
    A98(_) => "98"
    A99(_) => "99"
  }
}

///|
pub fn Addenda::line_num(self : Addenda) -> Int32 {
  match self {
    A02(a) => a.line_num
    A05(a) => a.line_num
    A10(a) => a.line_num
    A11(a) => a.line_num
    A12(a) => a.line_num
    A13(a) => a.line_num
    A14(a) => a.line_num
    A15(a) => a.line_num
    A16(a) => a.line_num
    A17(a) => a.line_num
    A18(a) => a.line_num
    A98(a) => a.line_num
    A99(a) => a.line_num
  }
}

///|
/// Parse any 94-character NACHA Record Type 7 (Addenda) into its typed variant.
pub fn parse_addenda(
  line : String,
  line_num : Int32,
) -> Result[Addenda, ParseError] {
  if line.length() != @spec.record_length {
    return Err(
      ParseError::new(
        line_num,
        1,
        "Addenda record must be 94 characters, got \{line.length()}",
      ),
    )
  }
  if @spec.slice_field(line, 0, 1) != "7" {
    return Err(ParseError::new(line_num, 1, "expected Addenda record type '7'"))
  }
  let code = @spec.slice_field(line, 1, 3)
  match code {
    "02" =>
      Ok(
        A02({
          reference_info_1: @spec.slice_field(line, 3, 10),
          reference_info_2: @spec.slice_field(line, 10, 13),
          terminal_id_code: @spec.slice_field(line, 13, 19),
          transaction_serial: @spec.slice_field(line, 19, 25),
          transaction_date: @spec.slice_field(line, 25, 29),
          auth_code_or_exp: @spec.slice_field(line, 29, 35),
          terminal_location: @spec.slice_field(line, 35, 62),
          terminal_city: @spec.slice_field(line, 62, 77),
          terminal_state: @spec.slice_field(line, 77, 79),
          trace_number: @spec.slice_field(line, 79, 94),
          line_num,
        }),
      )
    "05" => {
      let seq = match
        @spec.parse_int32_digits(@spec.slice_field(line, 83, 87)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 84, "invalid numeric SequenceNumber in Addenda05",
            ),
          )
      }
      let ed_seq = match
        @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 88, "invalid numeric EntryDetailSequence in Addenda05",
            ),
          )
      }
      Ok(
        A05({
          payment_related_info: @spec.slice_field(line, 3, 83),
          sequence_number: seq,
          entry_detail_sequence: ed_seq,
          line_num,
        }),
      )
    }
    "10" => {
      let amt = match
        @spec.parse_uint64_digits(@spec.slice_field(line, 6, 24)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 7, "invalid numeric ForeignPaymentAmount in Addenda10",
            ),
          )
      }
      let ed_seq = match
        @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 88, "invalid numeric EntryDetailSequence in Addenda10",
            ),
          )
      }
      Ok(
        A10({
          transaction_type_code: @spec.slice_field(line, 3, 6),
          foreign_payment_amount: amt,
          foreign_trace_number: @spec.slice_field(line, 24, 46),
          receiving_name: @spec.slice_field(line, 46, 81),
          reserved: @spec.slice_field(line, 81, 87),
          entry_detail_sequence: ed_seq,
          line_num,
        }),
      )
    }
    "11" => {
      let ed_seq = match
        @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 88, "invalid numeric EntryDetailSequence in Addenda11",
            ),
          )
      }
      Ok(
        A11({
          originator_name: @spec.slice_field(line, 3, 38),
          originator_street_address: @spec.slice_field(line, 38, 73),
          reserved: @spec.slice_field(line, 73, 87),
          entry_detail_sequence: ed_seq,
          line_num,
        }),
      )
    }
    "12" => {
      let ed_seq = match
        @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 88, "invalid numeric EntryDetailSequence in Addenda12",
            ),
          )
      }
      Ok(
        A12({
          originator_city_state: @spec.slice_field(line, 3, 38),
          originator_country_postal: @spec.slice_field(line, 38, 73),
          reserved: @spec.slice_field(line, 73, 87),
          entry_detail_sequence: ed_seq,
          line_num,
        }),
      )
    }
    "13" => {
      let ed_seq = match
        @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 88, "invalid numeric EntryDetailSequence in Addenda13",
            ),
          )
      }
      Ok(
        A13({
          odfi_name: @spec.slice_field(line, 3, 38),
          odfi_id_qualifier: @spec.slice_field(line, 38, 40),
          odfi_identification: @spec.slice_field(line, 40, 74),
          odfi_branch_country: @spec.slice_field(line, 74, 77),
          reserved: @spec.slice_field(line, 77, 87),
          entry_detail_sequence: ed_seq,
          line_num,
        }),
      )
    }
    "14" => {
      let ed_seq = match
        @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 88, "invalid numeric EntryDetailSequence in Addenda14",
            ),
          )
      }
      Ok(
        A14({
          rdfi_name: @spec.slice_field(line, 3, 38),
          rdfi_id_qualifier: @spec.slice_field(line, 38, 40),
          rdfi_identification: @spec.slice_field(line, 40, 74),
          rdfi_branch_country: @spec.slice_field(line, 74, 77),
          reserved: @spec.slice_field(line, 77, 87),
          entry_detail_sequence: ed_seq,
          line_num,
        }),
      )
    }
    "15" => {
      let ed_seq = match
        @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 88, "invalid numeric EntryDetailSequence in Addenda15",
            ),
          )
      }
      Ok(
        A15({
          receiver_id_number: @spec.slice_field(line, 3, 18),
          receiver_street_address: @spec.slice_field(line, 18, 53),
          reserved: @spec.slice_field(line, 53, 87),
          entry_detail_sequence: ed_seq,
          line_num,
        }),
      )
    }
    "16" => {
      let ed_seq = match
        @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 88, "invalid numeric EntryDetailSequence in Addenda16",
            ),
          )
      }
      Ok(
        A16({
          receiver_city_state: @spec.slice_field(line, 3, 38),
          receiver_country_postal: @spec.slice_field(line, 38, 73),
          reserved: @spec.slice_field(line, 73, 87),
          entry_detail_sequence: ed_seq,
          line_num,
        }),
      )
    }
    "17" => {
      let seq = match
        @spec.parse_int32_digits(@spec.slice_field(line, 83, 87)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 84, "invalid numeric SequenceNumber in Addenda17",
            ),
          )
      }
      let ed_seq = match
        @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 88, "invalid numeric EntryDetailSequence in Addenda17",
            ),
          )
      }
      Ok(
        A17({
          payment_related_info: @spec.slice_field(line, 3, 83),
          sequence_number: seq,
          entry_detail_sequence: ed_seq,
          line_num,
        }),
      )
    }
    "18" => {
      let seq = match
        @spec.parse_int32_digits(@spec.slice_field(line, 83, 87)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 84, "invalid numeric SequenceNumber in Addenda18",
            ),
          )
      }
      let ed_seq = match
        @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
        Some(v) => v
        None =>
          return Err(
            ParseError::new(
              line_num, 88, "invalid numeric EntryDetailSequence in Addenda18",
            ),
          )
      }
      Ok(
        A18({
          foreign_correspondent_name: @spec.slice_field(line, 3, 38),
          id_qualifier: @spec.slice_field(line, 38, 40),
          id_number: @spec.slice_field(line, 40, 74),
          branch_country: @spec.slice_field(line, 74, 77),
          reserved: @spec.slice_field(line, 77, 83),
          sequence_number: seq,
          entry_detail_sequence: ed_seq,
          line_num,
        }),
      )
    }
    "98" =>
      Ok(
        A98({
          change_code: @spec.slice_field(line, 3, 6),
          original_trace: @spec.slice_field(line, 6, 21),
          reserved1: @spec.slice_field(line, 21, 27),
          original_dfi: @spec.slice_field(line, 27, 35),
          corrected_data: @spec.slice_field(line, 35, 64),
          reserved2: @spec.slice_field(line, 64, 79),
          trace_number: @spec.slice_field(line, 79, 94),
          line_num,
        }),
      )
    "99" =>
      Ok(
        A99({
          return_code: @spec.slice_field(line, 3, 6),
          original_trace: @spec.slice_field(line, 6, 21),
          date_of_death: @spec.slice_field(line, 21, 27),
          original_dfi: @spec.slice_field(line, 27, 35),
          addenda_information: @spec.slice_field(line, 35, 79),
          trace_number: @spec.slice_field(line, 79, 94),
          line_num,
        }),
      )
    _ =>
      Err(
        ParseError::new(line_num, 2, "unsupported Addenda type code '\{code}'"),
      )
  }
}

///|
/// Serialize any Addenda variant into an exact 94-character NACHA line.
pub fn Addenda::to_line(self : Addenda) -> String {
  match self {
    A02(a) =>
      "702" +
      @spec.pad_right(a.reference_info_1, 7) +
      @spec.pad_right(a.reference_info_2, 3) +
      @spec.pad_right(a.terminal_id_code, 6) +
      @spec.pad_right(a.transaction_serial, 6) +
      @spec.pad_right(a.transaction_date, 4) +
      @spec.pad_right(a.auth_code_or_exp, 6) +
      @spec.pad_right(a.terminal_location, 27) +
      @spec.pad_right(a.terminal_city, 15) +
      @spec.pad_right(a.terminal_state, 2) +
      @spec.pad_left_zero(a.trace_number, 15)
    A05(a) =>
      "705" +
      @spec.pad_right(a.payment_related_info, 80) +
      @spec.format_int32_zero(a.sequence_number, 4) +
      @spec.format_int32_zero(a.entry_detail_sequence, 7)
    A10(a) =>
      "710" +
      @spec.pad_right(a.transaction_type_code, 3) +
      @spec.format_int64_zero(a.foreign_payment_amount, 18) +
      @spec.pad_right(a.foreign_trace_number, 22) +
      @spec.pad_right(a.receiving_name, 35) +
      @spec.pad_right(a.reserved, 6) +
      @spec.format_int32_zero(a.entry_detail_sequence, 7)
    A11(a) =>
      "711" +
      @spec.pad_right(a.originator_name, 35) +
      @spec.pad_right(a.originator_street_address, 35) +
      @spec.pad_right(a.reserved, 14) +
      @spec.format_int32_zero(a.entry_detail_sequence, 7)
    A12(a) =>
      "712" +
      @spec.pad_right(a.originator_city_state, 35) +
      @spec.pad_right(a.originator_country_postal, 35) +
      @spec.pad_right(a.reserved, 14) +
      @spec.format_int32_zero(a.entry_detail_sequence, 7)
    A13(a) =>
      "713" +
      @spec.pad_right(a.odfi_name, 35) +
      @spec.pad_right(a.odfi_id_qualifier, 2) +
      @spec.pad_right(a.odfi_identification, 34) +
      @spec.pad_right(a.odfi_branch_country, 3) +
      @spec.pad_right(a.reserved, 10) +
      @spec.format_int32_zero(a.entry_detail_sequence, 7)
    A14(a) =>
      "714" +
      @spec.pad_right(a.rdfi_name, 35) +
      @spec.pad_right(a.rdfi_id_qualifier, 2) +
      @spec.pad_right(a.rdfi_identification, 34) +
      @spec.pad_right(a.rdfi_branch_country, 3) +
      @spec.pad_right(a.reserved, 10) +
      @spec.format_int32_zero(a.entry_detail_sequence, 7)
    A15(a) =>
      "715" +
      @spec.pad_right(a.receiver_id_number, 15) +
      @spec.pad_right(a.receiver_street_address, 35) +
      @spec.pad_right(a.reserved, 34) +
      @spec.format_int32_zero(a.entry_detail_sequence, 7)
    A16(a) =>
      "716" +
      @spec.pad_right(a.receiver_city_state, 35) +
      @spec.pad_right(a.receiver_country_postal, 35) +
      @spec.pad_right(a.reserved, 14) +
      @spec.format_int32_zero(a.entry_detail_sequence, 7)
    A17(a) =>
      "717" +
      @spec.pad_right(a.payment_related_info, 80) +
      @spec.format_int32_zero(a.sequence_number, 4) +
      @spec.format_int32_zero(a.entry_detail_sequence, 7)
    A18(a) =>
      "718" +
      @spec.pad_right(a.foreign_correspondent_name, 35) +
      @spec.pad_right(a.id_qualifier, 2) +
      @spec.pad_right(a.id_number, 34) +
      @spec.pad_right(a.branch_country, 3) +
      @spec.pad_right(a.reserved, 6) +
      @spec.format_int32_zero(a.sequence_number, 4) +
      @spec.format_int32_zero(a.entry_detail_sequence, 7)
    A98(a) =>
      "798" +
      @spec.pad_right(a.change_code, 3) +
      @spec.pad_left_zero(a.original_trace, 15) +
      @spec.pad_right(a.reserved1, 6) +
      @spec.pad_left_zero(a.original_dfi, 8) +
      @spec.pad_right(a.corrected_data, 29) +
      @spec.pad_right(a.reserved2, 15) +
      @spec.pad_left_zero(a.trace_number, 15)
    A99(a) =>
      "799" +
      @spec.pad_right(a.return_code, 3) +
      @spec.pad_left_zero(a.original_trace, 15) +
      @spec.pad_right(a.date_of_death, 6) +
      @spec.pad_left_zero(a.original_dfi, 8) +
      @spec.pad_right(a.addenda_information, 44) +
      @spec.pad_left_zero(a.trace_number, 15)
  }
}
