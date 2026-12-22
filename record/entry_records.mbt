///|
/// Record Type 6: Standard NACHA Entry Detail Record (94 ASCII characters).
#derive(Debug, Eq)
pub(all) struct EntryDetail {
  transaction_code : Int32 // [1,3) 2 digits
  rdfi_identification : String // [3,11) 8 digits
  check_digit : String // [11,12) 1 digit
  dfi_account_number : String // [12,29) 17 chars
  amount : Int64 // [29,39) 10 digits (cents)
  identification_number : String // [39,54) 15 chars
  individual_name : String // [54,76) 22 chars
  discretionary_data : String // [76,78) 2 chars
  addenda_indicator : Int32 // [78,79) 0 or 1
  trace_number : String // [79,94) 15 digits
  line_num : Int32
}

///|
/// Parse a 94-character Standard Record Type 6 (Entry Detail).
pub fn parse_entry_detail(
  line : String,
  line_num : Int32,
) -> Result[EntryDetail, ParseError] {
  if line.length() != @spec.record_length {
    return Err(
      ParseError::new(
        line_num,
        1,
        "EntryDetail must be 94 characters, got \{line.length()}",
      ),
    )
  }
  if @spec.slice_field(line, 0, 1) != "6" {
    return Err(
      ParseError::new(line_num, 1, "expected EntryDetail record type '6'"),
    )
  }
  let transaction_code = match
    @spec.parse_int32_digits(@spec.slice_field(line, 1, 3)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 2, "invalid numeric TransactionCode in EntryDetail",
        ),
      )
  }
  let amount = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 29, 39)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(line_num, 30, "invalid numeric Amount in EntryDetail"),
      )
  }
  let addenda_indicator = match
    @spec.parse_int32_digits(@spec.slice_field(line, 78, 79)) {
    Some(v) if v == 0 || v == 1 => v
    _ =>
      return Err(
        ParseError::new(
          line_num, 79, "AddendaIndicator must be '0' or '1' in EntryDetail",
        ),
      )
  }
  Ok({
    transaction_code,
    rdfi_identification: @spec.slice_field(line, 3, 11),
    check_digit: @spec.slice_field(line, 11, 12),
    dfi_account_number: @spec.slice_field(line, 12, 29),
    amount,
    identification_number: @spec.slice_field(line, 39, 54),
    individual_name: @spec.slice_field(line, 54, 76),
    discretionary_data: @spec.slice_field(line, 76, 78),
    addenda_indicator,
    trace_number: @spec.slice_field(line, 79, 94),
    line_num,
  })
}

///|
/// Serialize a Standard EntryDetail into an exact 94-character NACHA line.
pub fn EntryDetail::to_line(self : EntryDetail) -> String {
  "6" +
  @spec.format_int32_zero(self.transaction_code, 2) +
  @spec.pad_left_zero(self.rdfi_identification, 8) +
  @spec.pad_right(self.check_digit, 1) +
  @spec.pad_right(self.dfi_account_number, 17) +
  @spec.format_int64_zero(self.amount, 10) +
  @spec.pad_right(self.identification_number, 15) +
  @spec.pad_right(self.individual_name, 22) +
  @spec.pad_right(self.discretionary_data, 2) +
  @spec.format_int32_zero(self.addenda_indicator, 1) +
  @spec.pad_left_zero(self.trace_number, 15)
}

///|
/// Record Type 6 (IAT Variant): International ACH Transaction Entry Detail.
#derive(Debug, Eq)
pub(all) struct IatEntryDetail {
  transaction_code : Int32 // [1,3)
  rdfi_identification : String // [3,11) 8 digits
  check_digit : String // [11,12) 1 digit
  addenda_records_count : Int32 // [12,16) 4 digits
  reserved1 : String // [16,29) 13 spaces
  amount : Int64 // [29,39) 10 digits (cents)
  dfi_account_number : String // [39,74) 35 chars
  reserved2 : String // [74,76) 2 spaces
  ofac_screening_indicator : String // [76,77) 1 char
  secondary_ofac_indicator : String // [77,78) 1 char
  addenda_indicator : Int32 // [78,79) 1
  trace_number : String // [79,94) 15 digits
  line_num : Int32
}

///|
/// Parse a 94-character IAT Record Type 6 (Entry Detail).
pub fn parse_iat_entry_detail(
  line : String,
  line_num : Int32,
) -> Result[IatEntryDetail, ParseError] {
  if line.length() != @spec.record_length {
    return Err(
      ParseError::new(
        line_num,
        1,
        "IatEntryDetail must be 94 characters, got \{line.length()}",
      ),
    )
  }
  if @spec.slice_field(line, 0, 1) != "6" {
    return Err(
      ParseError::new(line_num, 1, "expected IatEntryDetail record type '6'"),
    )
  }
  let transaction_code = match
    @spec.parse_int32_digits(@spec.slice_field(line, 1, 3)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 2, "invalid numeric TransactionCode in IatEntryDetail",
        ),
      )
  }
  let addenda_records_count = match
    @spec.parse_int32_digits(@spec.slice_field(line, 12, 16)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 13, "invalid numeric AddendaRecords in IatEntryDetail",
        ),
      )
  }
  let amount = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 29, 39)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 30, "invalid numeric Amount in IatEntryDetail",
        ),
      )
  }
  let addenda_indicator = match
    @spec.parse_int32_digits(@spec.slice_field(line, 78, 79)) {
    Some(v) if v == 0 || v == 1 => v
    _ =>
      return Err(
        ParseError::new(
          line_num, 79, "AddendaIndicator must be '0' or '1' in IatEntryDetail",
        ),
      )
  }
  Ok({
    transaction_code,
    rdfi_identification: @spec.slice_field(line, 3, 11),
    check_digit: @spec.slice_field(line, 11, 12),
    addenda_records_count,
    reserved1: @spec.slice_field(line, 16, 29),
    amount,
    dfi_account_number: @spec.slice_field(line, 39, 74),
    reserved2: @spec.slice_field(line, 74, 76),
    ofac_screening_indicator: @spec.slice_field(line, 76, 77),
    secondary_ofac_indicator: @spec.slice_field(line, 77, 78),
    addenda_indicator,
    trace_number: @spec.slice_field(line, 79, 94),
    line_num,
  })
}

///|
/// Serialize an IatEntryDetail into an exact 94-character NACHA line.
pub fn IatEntryDetail::to_line(self : IatEntryDetail) -> String {
  "6" +
  @spec.format_int32_zero(self.transaction_code, 2) +
  @spec.pad_left_zero(self.rdfi_identification, 8) +
  @spec.pad_right(self.check_digit, 1) +
  @spec.format_int32_zero(self.addenda_records_count, 4) +
  @spec.pad_right(self.reserved1, 13) +
  @spec.format_int64_zero(self.amount, 10) +
  @spec.pad_right(self.dfi_account_number, 35) +
  @spec.pad_right(self.reserved2, 2) +
  @spec.pad_right(self.ofac_screening_indicator, 1) +
  @spec.pad_right(self.secondary_ofac_indicator, 1) +
  @spec.format_int32_zero(self.addenda_indicator, 1) +
  @spec.pad_left_zero(self.trace_number, 15)
}

///|
/// Record Type 6 (ADV Variant): Automated Accounting Advice Entry Detail (12-digit amount).
#derive(Debug, Eq)
pub(all) struct AdvEntryDetail {
  transaction_code : Int32 // [1,3) 81-88
  rdfi_identification : String // [3,11) 8 digits
  check_digit : String // [11,12) 1 digit
  dfi_account_number : String // [12,27) 15 chars
  amount : Int64 // [27,39) 12 digits (cents)
  advice_routing_number : String // [39,48) 9 chars
  file_identification : String // [48,53) 5 chars
  ach_operator_data : String // [53,54) 1 char
  individual_name : String // [54,76) 22 chars
  discretionary_data : String // [76,78) 2 chars
  addenda_indicator : Int32 // [78,79) 0
  ach_operator_routing : String // [79,87) 8 digits
  julian_day : String // [87,90) 3 digits
  sequence_number : String // [90,94) 4 digits
  line_num : Int32
}

///|
/// Parse a 94-character ADV Record Type 6 (Entry Detail).
pub fn parse_adv_entry_detail(
  line : String,
  line_num : Int32,
) -> Result[AdvEntryDetail, ParseError] {
  if line.length() != @spec.record_length {
    return Err(
      ParseError::new(
        line_num,
        1,
        "AdvEntryDetail must be 94 characters, got \{line.length()}",
      ),
    )
  }
  if @spec.slice_field(line, 0, 1) != "6" {
    return Err(
      ParseError::new(line_num, 1, "expected AdvEntryDetail record type '6'"),
    )
  }
  let transaction_code = match
    @spec.parse_int32_digits(@spec.slice_field(line, 1, 3)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 2, "invalid numeric TransactionCode in AdvEntryDetail",
        ),
      )
  }
  let amount = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 27, 39)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 28, "invalid numeric Amount in AdvEntryDetail",
        ),
      )
  }
  let addenda_indicator = match
    @spec.parse_int32_digits(@spec.slice_field(line, 78, 79)) {
    Some(v) if v == 0 || v == 1 => v
    _ =>
      return Err(
        ParseError::new(
          line_num, 79, "AddendaIndicator must be '0' or '1' in AdvEntryDetail",
        ),
      )
  }
  Ok({
    transaction_code,
    rdfi_identification: @spec.slice_field(line, 3, 11),
    check_digit: @spec.slice_field(line, 11, 12),
    dfi_account_number: @spec.slice_field(line, 12, 27),
    amount,
    advice_routing_number: @spec.slice_field(line, 39, 48),
    file_identification: @spec.slice_field(line, 48, 53),
    ach_operator_data: @spec.slice_field(line, 53, 54),
    individual_name: @spec.slice_field(line, 54, 76),
    discretionary_data: @spec.slice_field(line, 76, 78),
    addenda_indicator,
    ach_operator_routing: @spec.slice_field(line, 79, 87),
    julian_day: @spec.slice_field(line, 87, 90),
    sequence_number: @spec.slice_field(line, 90, 94),
    line_num,
  })
}

///|
/// Serialize an AdvEntryDetail into an exact 94-character NACHA line.
pub fn AdvEntryDetail::to_line(self : AdvEntryDetail) -> String {
  "6" +
  @spec.format_int32_zero(self.transaction_code, 2) +
  @spec.pad_left_zero(self.rdfi_identification, 8) +
  @spec.pad_right(self.check_digit, 1) +
  @spec.pad_right(self.dfi_account_number, 15) +
  @spec.format_int64_zero(self.amount, 12) +
  @spec.pad_right(self.advice_routing_number, 9) +
  @spec.pad_right(self.file_identification, 5) +
  @spec.pad_right(self.ach_operator_data, 1) +
  @spec.pad_right(self.individual_name, 22) +
  @spec.pad_right(self.discretionary_data, 2) +
  @spec.format_int32_zero(self.addenda_indicator, 1) +
  @spec.pad_left_zero(self.ach_operator_routing, 8) +
  @spec.pad_left_zero(self.julian_day, 3) +
  @spec.pad_left_zero(self.sequence_number, 4)
}
