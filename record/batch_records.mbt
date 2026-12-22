///|
/// Record Type 5: Standard Company/Batch Header Record (94 ASCII characters).
#derive(Debug, Eq)
pub(all) struct BatchHeader {
  service_class_code : Int32 // [1,4) 200/220/225/280
  company_name : String // [4,20) 16 chars
  company_discretionary_data : String // [20,40) 20 chars
  company_identification : String // [40,50) 10 chars
  sec_code : String // [50,53) 3 chars
  company_entry_description : String // [53,63) 10 chars
  company_descriptive_date : String // [63,69) 6 chars
  effective_entry_date : String // [69,75) YYMMDD
  settlement_date : String // [75,78) 3 chars (Julian or spaces)
  originator_status_code : String // [78,79) 1 char
  odfi_identification : String // [79,87) 8 digits
  batch_number : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Parse a 94-character Standard Record Type 5 (Batch Header).
pub fn parse_batch_header(
  line : String,
  line_num : Int32,
) -> Result[BatchHeader, ParseError] {
  if line.length() != @spec.record_length {
    return Err(
      ParseError::new(
        line_num,
        1,
        "BatchHeader must be 94 characters, got \{line.length()}",
      ),
    )
  }
  if @spec.slice_field(line, 0, 1) != "5" {
    return Err(
      ParseError::new(line_num, 1, "expected BatchHeader record type '5'"),
    )
  }
  let service_class_code = match
    @spec.parse_int32_digits(@spec.slice_field(line, 1, 4)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 2, "invalid numeric ServiceClassCode in BatchHeader",
        ),
      )
  }
  let batch_number = match
    @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 88, "invalid numeric BatchNumber in BatchHeader",
        ),
      )
  }
  Ok({
    service_class_code,
    company_name: @spec.slice_field(line, 4, 20),
    company_discretionary_data: @spec.slice_field(line, 20, 40),
    company_identification: @spec.slice_field(line, 40, 50),
    sec_code: @spec.slice_field(line, 50, 53),
    company_entry_description: @spec.slice_field(line, 53, 63),
    company_descriptive_date: @spec.slice_field(line, 63, 69),
    effective_entry_date: @spec.slice_field(line, 69, 75),
    settlement_date: @spec.slice_field(line, 75, 78),
    originator_status_code: @spec.slice_field(line, 78, 79),
    odfi_identification: @spec.slice_field(line, 79, 87),
    batch_number,
    line_num,
  })
}

///|
/// Serialize a Standard BatchHeader into an exact 94-character NACHA line.
pub fn BatchHeader::to_line(self : BatchHeader) -> String {
  "5" +
  @spec.format_int32_zero(self.service_class_code, 3) +
  @spec.pad_right(self.company_name, 16) +
  @spec.pad_right(self.company_discretionary_data, 20) +
  @spec.pad_right(self.company_identification, 10) +
  @spec.pad_right(self.sec_code, 3) +
  @spec.pad_right(self.company_entry_description, 10) +
  @spec.pad_right(self.company_descriptive_date, 6) +
  @spec.pad_right(self.effective_entry_date, 6) +
  @spec.pad_right(self.settlement_date, 3) +
  @spec.pad_right(self.originator_status_code, 1) +
  @spec.pad_left_zero(self.odfi_identification, 8) +
  @spec.format_int32_zero(self.batch_number, 7)
}

///|
/// Record Type 5 (IAT Variant): International ACH Transaction Batch Header.
#derive(Debug, Eq)
pub(all) struct IatBatchHeader {
  service_class_code : Int32 // [1,4)
  iat_indicator : String // [4,20) 16 chars
  foreign_exchange_indicator : String // [20,22) FV/VF/FF
  foreign_exchange_ref_indicator : String // [22,23) 1/2/3/space
  foreign_exchange_reference : String // [23,38) 15 chars
  iso_destination_country : String // [38,40) 2 chars
  originator_identification : String // [40,50) 10 chars
  sec_code : String // [50,53) "IAT"
  company_entry_description : String // [53,63) 10 chars
  iso_originating_currency : String // [63,66) 3 chars
  iso_destination_currency : String // [66,69) 3 chars
  effective_entry_date : String // [69,75) YYMMDD
  settlement_date : String // [75,78) 3 chars
  originator_status_code : String // [78,79) 1 char
  odfi_identification : String // [79,87) 8 digits
  batch_number : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Parse a 94-character IAT Record Type 5 (Batch Header).
pub fn parse_iat_batch_header(
  line : String,
  line_num : Int32,
) -> Result[IatBatchHeader, ParseError] {
  if line.length() != @spec.record_length {
    return Err(
      ParseError::new(
        line_num,
        1,
        "IatBatchHeader must be 94 characters, got \{line.length()}",
      ),
    )
  }
  if @spec.slice_field(line, 0, 1) != "5" {
    return Err(
      ParseError::new(line_num, 1, "expected IatBatchHeader record type '5'"),
    )
  }
  let service_class_code = match
    @spec.parse_int32_digits(@spec.slice_field(line, 1, 4)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 2, "invalid numeric ServiceClassCode in IatBatchHeader",
        ),
      )
  }
  let batch_number = match
    @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 88, "invalid numeric BatchNumber in IatBatchHeader",
        ),
      )
  }
  Ok({
    service_class_code,
    iat_indicator: @spec.slice_field(line, 4, 20),
    foreign_exchange_indicator: @spec.slice_field(line, 20, 22),
    foreign_exchange_ref_indicator: @spec.slice_field(line, 22, 23),
    foreign_exchange_reference: @spec.slice_field(line, 23, 38),
    iso_destination_country: @spec.slice_field(line, 38, 40),
    originator_identification: @spec.slice_field(line, 40, 50),
    sec_code: @spec.slice_field(line, 50, 53),
    company_entry_description: @spec.slice_field(line, 53, 63),
    iso_originating_currency: @spec.slice_field(line, 63, 66),
    iso_destination_currency: @spec.slice_field(line, 66, 69),
    effective_entry_date: @spec.slice_field(line, 69, 75),
    settlement_date: @spec.slice_field(line, 75, 78),
    originator_status_code: @spec.slice_field(line, 78, 79),
    odfi_identification: @spec.slice_field(line, 79, 87),
    batch_number,
    line_num,
  })
}

///|
/// Serialize an IatBatchHeader into an exact 94-character NACHA line.
pub fn IatBatchHeader::to_line(self : IatBatchHeader) -> String {
  "5" +
  @spec.format_int32_zero(self.service_class_code, 3) +
  @spec.pad_right(self.iat_indicator, 16) +
  @spec.pad_right(self.foreign_exchange_indicator, 2) +
  @spec.pad_right(self.foreign_exchange_ref_indicator, 1) +
  @spec.pad_right(self.foreign_exchange_reference, 15) +
  @spec.pad_right(self.iso_destination_country, 2) +
  @spec.pad_right(self.originator_identification, 10) +
  @spec.pad_right(self.sec_code, 3) +
  @spec.pad_right(self.company_entry_description, 10) +
  @spec.pad_right(self.iso_originating_currency, 3) +
  @spec.pad_right(self.iso_destination_currency, 3) +
  @spec.pad_right(self.effective_entry_date, 6) +
  @spec.pad_right(self.settlement_date, 3) +
  @spec.pad_right(self.originator_status_code, 1) +
  @spec.pad_left_zero(self.odfi_identification, 8) +
  @spec.format_int32_zero(self.batch_number, 7)
}

///|
/// Record Type 8: Standard Company/Batch Control Record.
#derive(Debug, Eq)
pub(all) struct BatchControl {
  service_class_code : Int32 // [1,4)
  entry_addenda_count : Int32 // [4,10) 6 digits
  entry_hash : Int64 // [10,20) 10 digits
  total_debit : Int64 // [20,32) 12 digits (cents)
  total_credit : Int64 // [32,44) 12 digits (cents)
  company_identification : String // [44,54) 10 chars
  message_auth_code : String // [54,73) 19 chars
  reserved : String // [73,79) 6 spaces
  odfi_identification : String // [79,87) 8 digits
  batch_number : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Parse a 94-character Standard Record Type 8 (Batch Control).
pub fn parse_batch_control(
  line : String,
  line_num : Int32,
) -> Result[BatchControl, ParseError] {
  if line.length() != @spec.record_length {
    return Err(
      ParseError::new(
        line_num,
        1,
        "BatchControl must be 94 characters, got \{line.length()}",
      ),
    )
  }
  if @spec.slice_field(line, 0, 1) != "8" {
    return Err(
      ParseError::new(line_num, 1, "expected BatchControl record type '8'"),
    )
  }
  let service_class_code = match
    @spec.parse_int32_digits(@spec.slice_field(line, 1, 4)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 2, "invalid numeric ServiceClassCode in BatchControl",
        ),
      )
  }
  let entry_addenda_count = match
    @spec.parse_int32_digits(@spec.slice_field(line, 4, 10)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 5, "invalid numeric EntryAddendaCount in BatchControl",
        ),
      )
  }
  let entry_hash = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 10, 20)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 11, "invalid numeric EntryHash in BatchControl",
        ),
      )
  }
  let total_debit = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 20, 32)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 21, "invalid numeric TotalDebit in BatchControl",
        ),
      )
  }
  let total_credit = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 32, 44)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 33, "invalid numeric TotalCredit in BatchControl",
        ),
      )
  }
  let batch_number = match
    @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 88, "invalid numeric BatchNumber in BatchControl",
        ),
      )
  }
  Ok({
    service_class_code,
    entry_addenda_count,
    entry_hash,
    total_debit,
    total_credit,
    company_identification: @spec.slice_field(line, 44, 54),
    message_auth_code: @spec.slice_field(line, 54, 73),
    reserved: @spec.slice_field(line, 73, 79),
    odfi_identification: @spec.slice_field(line, 79, 87),
    batch_number,
    line_num,
  })
}

///|
/// Serialize a Standard BatchControl into an exact 94-character NACHA line.
pub fn BatchControl::to_line(self : BatchControl) -> String {
  "8" +
  @spec.format_int32_zero(self.service_class_code, 3) +
  @spec.format_int32_zero(self.entry_addenda_count, 6) +
  @spec.format_int64_zero(self.entry_hash, 10) +
  @spec.format_int64_zero(self.total_debit, 12) +
  @spec.format_int64_zero(self.total_credit, 12) +
  @spec.pad_right(self.company_identification, 10) +
  @spec.pad_right(self.message_auth_code, 19) +
  @spec.pad_right(self.reserved, 6) +
  @spec.pad_left_zero(self.odfi_identification, 8) +
  @spec.format_int32_zero(self.batch_number, 7)
}

///|
/// Record Type 8 (ADV Variant): Automated Accounting Advice Batch Control (20-digit amounts).
#derive(Debug, Eq)
pub(all) struct AdvBatchControl {
  service_class_code : Int32 // [1,4) 280
  entry_addenda_count : Int32 // [4,10)
  entry_hash : Int64 // [10,20)
  total_debit : Int64 // [20,40) 20 digits
  total_credit : Int64 // [40,60) 20 digits
  ach_operator_data : String // [60,79) 19 chars
  odfi_identification : String // [79,87) 8 digits
  batch_number : Int32 // [87,94) 7 digits
  line_num : Int32
}

///|
/// Parse a 94-character ADV Batch Control Record.
pub fn parse_adv_batch_control(
  line : String,
  line_num : Int32,
) -> Result[AdvBatchControl, ParseError] {
  if line.length() != @spec.record_length {
    return Err(
      ParseError::new(
        line_num,
        1,
        "AdvBatchControl must be 94 characters, got \{line.length()}",
      ),
    )
  }
  if @spec.slice_field(line, 0, 1) != "8" {
    return Err(
      ParseError::new(line_num, 1, "expected AdvBatchControl record type '8'"),
    )
  }
  let service_class_code = match
    @spec.parse_int32_digits(@spec.slice_field(line, 1, 4)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 2, "invalid numeric ServiceClassCode in AdvBatchControl",
        ),
      )
  }
  let entry_addenda_count = match
    @spec.parse_int32_digits(@spec.slice_field(line, 4, 10)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 5, "invalid numeric EntryAddendaCount in AdvBatchControl",
        ),
      )
  }
  let entry_hash = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 10, 20)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 11, "invalid numeric EntryHash in AdvBatchControl",
        ),
      )
  }
  let total_debit = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 20, 40)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 21, "invalid numeric TotalDebit in AdvBatchControl",
        ),
      )
  }
  let total_credit = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 40, 60)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 41, "invalid numeric TotalCredit in AdvBatchControl",
        ),
      )
  }
  let batch_number = match
    @spec.parse_int32_digits(@spec.slice_field(line, 87, 94)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 88, "invalid numeric BatchNumber in AdvBatchControl",
        ),
      )
  }
  Ok({
    service_class_code,
    entry_addenda_count,
    entry_hash,
    total_debit,
    total_credit,
    ach_operator_data: @spec.slice_field(line, 60, 79),
    odfi_identification: @spec.slice_field(line, 79, 87),
    batch_number,
    line_num,
  })
}

///|
/// Serialize an AdvBatchControl into an exact 94-character NACHA line.
pub fn AdvBatchControl::to_line(self : AdvBatchControl) -> String {
  "8" +
  @spec.format_int32_zero(self.service_class_code, 3) +
  @spec.format_int32_zero(self.entry_addenda_count, 6) +
  @spec.format_int64_zero(self.entry_hash, 10) +
  @spec.format_int64_zero(self.total_debit, 20) +
  @spec.format_int64_zero(self.total_credit, 20) +
  @spec.pad_right(self.ach_operator_data, 19) +
  @spec.pad_left_zero(self.odfi_identification, 8) +
  @spec.format_int32_zero(self.batch_number, 7)
}
