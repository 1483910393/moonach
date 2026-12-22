///|
/// Record Type 1: NACHA File Header Record (94 ASCII characters).
#derive(Debug, Eq)
pub(all) struct FileHeader {
  priority_code : String // [1,3) "01"
  immediate_destination : String // [3,13) 10 chars (usually " " + 9-digit ABA)
  immediate_origin : String // [13,23) 10 chars
  file_creation_date : String // [23,29) YYMMDD
  file_creation_time : String // [29,33) HHMM (optional spaces)
  file_id_modifier : String // [33,34) A-Z or 0-9
  record_size : String // [34,37) "094"
  blocking_factor : String // [37,39) "10"
  format_code : String // [39,40) "1"
  immediate_destination_name : String // [40,63) 23 chars
  immediate_origin_name : String // [63,86) 23 chars
  reference_code : String // [86,94) 8 chars
  line_num : Int32
}

///|
/// Parse a 94-character Record Type 1 (File Header).
pub fn parse_file_header(
  line : String,
  line_num : Int32,
) -> Result[FileHeader, ParseError] {
  if line.length() != @spec.record_length {
    return Err(
      ParseError::new(
        line_num,
        1,
        "FileHeader must be 94 characters, got \{line.length()}",
      ),
    )
  }
  if @spec.slice_field(line, 0, 1) != "1" {
    return Err(
      ParseError::new(line_num, 1, "expected FileHeader record type '1'"),
    )
  }
  Ok({
    priority_code: @spec.slice_field(line, 1, 3),
    immediate_destination: @spec.slice_field(line, 3, 13),
    immediate_origin: @spec.slice_field(line, 13, 23),
    file_creation_date: @spec.slice_field(line, 23, 29),
    file_creation_time: @spec.slice_field(line, 29, 33),
    file_id_modifier: @spec.slice_field(line, 33, 34),
    record_size: @spec.slice_field(line, 34, 37),
    blocking_factor: @spec.slice_field(line, 37, 39),
    format_code: @spec.slice_field(line, 39, 40),
    immediate_destination_name: @spec.slice_field(line, 40, 63),
    immediate_origin_name: @spec.slice_field(line, 63, 86),
    reference_code: @spec.slice_field(line, 86, 94),
    line_num,
  })
}

///|
/// Serialize a FileHeader into an exact 94-character NACHA line.
pub fn FileHeader::to_line(self : FileHeader) -> String {
  "1" +
  @spec.pad_left_zero(self.priority_code, 2) +
  @spec.pad_left_space(self.immediate_destination, 10) +
  @spec.pad_left_space(self.immediate_origin, 10) +
  @spec.pad_right(self.file_creation_date, 6) +
  @spec.pad_right(self.file_creation_time, 4) +
  @spec.pad_right(self.file_id_modifier, 1) +
  @spec.pad_left_zero(self.record_size, 3) +
  @spec.pad_left_zero(self.blocking_factor, 2) +
  @spec.pad_right(self.format_code, 1) +
  @spec.pad_right(self.immediate_destination_name, 23) +
  @spec.pad_right(self.immediate_origin_name, 23) +
  @spec.pad_right(self.reference_code, 8)
}

///|
/// Record Type 9: Standard NACHA File Control Record (12-digit debit/credit totals).
#derive(Debug, Eq)
pub(all) struct FileControl {
  batch_count : Int32 // [1,7)
  block_count : Int32 // [7,13)
  entry_addenda_count : Int32 // [13,21)
  entry_hash : Int64 // [21,31)
  total_debit : Int64 // [31,43) 12 digits (cents)
  total_credit : Int64 // [43,55) 12 digits (cents)
  reserved : String // [55,94) 39 spaces
  line_num : Int32
}

///|
/// Parse a 94-character Standard Record Type 9 (File Control).
pub fn parse_file_control(
  line : String,
  line_num : Int32,
) -> Result[FileControl, ParseError] {
  if line.length() != @spec.record_length {
    return Err(
      ParseError::new(
        line_num,
        1,
        "FileControl must be 94 characters, got \{line.length()}",
      ),
    )
  }
  if @spec.slice_field(line, 0, 1) != "9" {
    return Err(
      ParseError::new(line_num, 1, "expected FileControl record type '9'"),
    )
  }
  let batch_count = match
    @spec.parse_int32_digits(@spec.slice_field(line, 1, 7)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 2, "invalid numeric BatchCount in FileControl",
        ),
      )
  }
  let block_count = match
    @spec.parse_int32_digits(@spec.slice_field(line, 7, 13)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 8, "invalid numeric BlockCount in FileControl",
        ),
      )
  }
  let entry_addenda_count = match
    @spec.parse_int32_digits(@spec.slice_field(line, 13, 21)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 14, "invalid numeric EntryAddendaCount in FileControl",
        ),
      )
  }
  let entry_hash = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 21, 31)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 22, "invalid numeric EntryHash in FileControl",
        ),
      )
  }
  let total_debit = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 31, 43)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 32, "invalid numeric TotalDebit in FileControl",
        ),
      )
  }
  let total_credit = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 43, 55)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 44, "invalid numeric TotalCredit in FileControl",
        ),
      )
  }
  Ok({
    batch_count,
    block_count,
    entry_addenda_count,
    entry_hash,
    total_debit,
    total_credit,
    reserved: @spec.slice_field(line, 55, 94),
    line_num,
  })
}

///|
/// Serialize a Standard FileControl into an exact 94-character NACHA line.
pub fn FileControl::to_line(self : FileControl) -> String {
  "9" +
  @spec.format_int32_zero(self.batch_count, 6) +
  @spec.format_int32_zero(self.block_count, 6) +
  @spec.format_int32_zero(self.entry_addenda_count, 8) +
  @spec.format_int64_zero(self.entry_hash, 10) +
  @spec.format_int64_zero(self.total_debit, 12) +
  @spec.format_int64_zero(self.total_credit, 12) +
  @spec.pad_right(self.reserved, 39)
}

///|
/// Record Type 9 (ADV Variant): File Control Record with 20-digit debit/credit totals.
#derive(Debug, Eq)
pub(all) struct AdvFileControl {
  batch_count : Int32 // [1,7)
  block_count : Int32 // [7,13)
  entry_addenda_count : Int32 // [13,21)
  entry_hash : Int64 // [21,31)
  total_debit : Int64 // [31,51) 20 digits (cents)
  total_credit : Int64 // [51,71) 20 digits (cents)
  reserved : String // [71,94) 23 spaces
  line_num : Int32
}

///|
/// Parse a 94-character ADV File Control Record.
pub fn parse_adv_file_control(
  line : String,
  line_num : Int32,
) -> Result[AdvFileControl, ParseError] {
  if line.length() != @spec.record_length {
    return Err(
      ParseError::new(
        line_num,
        1,
        "AdvFileControl must be 94 characters, got \{line.length()}",
      ),
    )
  }
  if @spec.slice_field(line, 0, 1) != "9" {
    return Err(
      ParseError::new(line_num, 1, "expected AdvFileControl record type '9'"),
    )
  }
  let batch_count = match
    @spec.parse_int32_digits(@spec.slice_field(line, 1, 7)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 2, "invalid numeric BatchCount in AdvFileControl",
        ),
      )
  }
  let block_count = match
    @spec.parse_int32_digits(@spec.slice_field(line, 7, 13)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 8, "invalid numeric BlockCount in AdvFileControl",
        ),
      )
  }
  let entry_addenda_count = match
    @spec.parse_int32_digits(@spec.slice_field(line, 13, 21)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 14, "invalid numeric EntryAddendaCount in AdvFileControl",
        ),
      )
  }
  let entry_hash = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 21, 31)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 22, "invalid numeric EntryHash in AdvFileControl",
        ),
      )
  }
  let total_debit = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 31, 51)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 32, "invalid numeric TotalDebit in AdvFileControl",
        ),
      )
  }
  let total_credit = match
    @spec.parse_uint64_digits(@spec.slice_field(line, 51, 71)) {
    Some(v) => v
    None =>
      return Err(
        ParseError::new(
          line_num, 52, "invalid numeric TotalCredit in AdvFileControl",
        ),
      )
  }
  Ok({
    batch_count,
    block_count,
    entry_addenda_count,
    entry_hash,
    total_debit,
    total_credit,
    reserved: @spec.slice_field(line, 71, 94),
    line_num,
  })
}

///|
/// Serialize an AdvFileControl into an exact 94-character NACHA line.
pub fn AdvFileControl::to_line(self : AdvFileControl) -> String {
  "9" +
  @spec.format_int32_zero(self.batch_count, 6) +
  @spec.format_int32_zero(self.block_count, 6) +
  @spec.format_int32_zero(self.entry_addenda_count, 8) +
  @spec.format_int64_zero(self.entry_hash, 10) +
  @spec.format_int64_zero(self.total_debit, 20) +
  @spec.format_int64_zero(self.total_credit, 20) +
  @spec.pad_right(self.reserved, 23)
}
