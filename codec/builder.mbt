///|
/// Fluent builder for constructing NACHA-compliant standard ACH batches with automatic trace numbering.
pub struct BatchBuilder {
  header : @record.BatchHeader
  entries : Array[@record.Entry]
  mut next_seq : Int32
}

///|
pub fn BatchBuilder::new(
  service_class_code~ : Int32,
  company_name~ : String,
  company_identification~ : String,
  sec_code~ : String,
  company_entry_description~ : String,
  effective_entry_date~ : String,
  odfi_identification~ : String,
  company_discretionary_data~ : String = "",
  company_descriptive_date~ : String = "",
  originator_status_code~ : String = "1",
  batch_number~ : Int32 = 1,
) -> BatchBuilder {
  let header : @record.BatchHeader = {
    service_class_code,
    company_name: @spec.pad_right(company_name, 16),
    company_discretionary_data: @spec.pad_right(company_discretionary_data, 20),
    company_identification: @spec.pad_right(company_identification, 10),
    sec_code: @spec.pad_right(sec_code, 3),
    company_entry_description: @spec.pad_right(company_entry_description, 10),
    company_descriptive_date: @spec.pad_right(company_descriptive_date, 6),
    effective_entry_date: @spec.pad_right(effective_entry_date, 6),
    settlement_date: "   ",
    originator_status_code: @spec.pad_right(originator_status_code, 1),
    odfi_identification: @spec.pad_left_zero(odfi_identification, 8),
    batch_number,
    line_num: 2,
  }
  { header, entries: [], next_seq: 1, }
}

///|
pub fn BatchBuilder::add_entry(
  self : BatchBuilder,
  transaction_code~ : Int32,
  rdfi_routing9~ : String,
  dfi_account_number~ : String,
  amount~ : Int64,
  identification_number~ : String = "",
  individual_name~ : String,
  discretionary_data~ : String = "",
  trace_number~ : String = "",
  addenda05~ : Array[String] = [],
) -> BatchBuilder {
  let seq = self.next_seq
  self.next_seq += 1
  let trace = if trace_number.is_empty() {
    self.header.odfi_identification + @spec.format_int32_zero(seq, 7)
  } else {
    trace_number
  }
  let tail7 = @spec.parse_int32_digits(@spec.slice_field(trace, 8, 15)).unwrap_or(
    seq,
  )
  let rdfi8 = @spec.slice_field(rdfi_routing9, 0, 8)
  let cd = @spec.slice_field(rdfi_routing9, 8, 9)
  let addenda : Array[@record.Addenda] = []
  for i, info in addenda05 {
    addenda.push(
      @record.Addenda::A05({
        payment_related_info: @spec.pad_right(info, 80),
        sequence_number: i + 1,
        entry_detail_sequence: tail7,
        line_num: 0,
      }),
    )
  }
  let detail = @record.EntryDetailKind::Standard({
    transaction_code,
    rdfi_identification: rdfi8,
    check_digit: cd,
    dfi_account_number: @spec.pad_right(dfi_account_number, 17),
    amount,
    identification_number: @spec.pad_right(identification_number, 15),
    individual_name: @spec.pad_right(individual_name, 22),
    discretionary_data: @spec.pad_right(discretionary_data, 2),
    addenda_indicator: if addenda.is_empty() {
      0
    } else {
      1
    },
    trace_number: trace,
    line_num: 0,
  })
  self.entries.push({ detail, addenda, })
  self
}

///|
pub fn BatchBuilder::add_raw_entry(
  self : BatchBuilder,
  entry : @record.Entry,
) -> BatchBuilder {
  self.entries.push(entry)
  self.next_seq += 1
  self
}

///|
pub fn BatchBuilder::build(self : BatchBuilder) -> @record.Batch {
  let control = @record.BatchControlKind::Standard({
    service_class_code: self.header.service_class_code,
    entry_addenda_count: 0,
    entry_hash: 0L,
    total_debit: 0L,
    total_credit: 0L,
    company_identification: self.header.company_identification,
    message_auth_code: @spec.repeat_char(' ', 19),
    reserved: @spec.repeat_char(' ', 6),
    odfi_identification: self.header.odfi_identification,
    batch_number: self.header.batch_number,
    line_num: 0,
  })
  {
    header: @record.BatchHeaderKind::Standard(self.header),
    entries: self.entries,
    control,
  }
}

///|
/// Fluent builder for assembling complete NACHA ACH files with automatic control calculation.
pub struct FileBuilder {
  header : @record.FileHeader
  batches : Array[@record.Batch]
}

///|
pub fn FileBuilder::new(
  immediate_destination~ : String,
  immediate_origin~ : String,
  file_creation_date~ : String,
  file_creation_time~ : String = "0000",
  file_id_modifier~ : String = "A",
  immediate_destination_name~ : String = "",
  immediate_origin_name~ : String = "",
  reference_code~ : String = "",
) -> FileBuilder {
  let dest = if immediate_destination.length() == 9 {
    " " + immediate_destination
  } else {
    @spec.pad_left_space(immediate_destination, 10)
  }
  let orig = if immediate_origin.length() == 9 {
    " " + immediate_origin
  } else {
    @spec.pad_left_space(immediate_origin, 10)
  }
  let header : @record.FileHeader = {
    priority_code: "01",
    immediate_destination: dest,
    immediate_origin: orig,
    file_creation_date: @spec.pad_right(file_creation_date, 6),
    file_creation_time: @spec.pad_right(file_creation_time, 4),
    file_id_modifier: @spec.pad_right(file_id_modifier, 1),
    record_size: "094",
    blocking_factor: "10",
    format_code: "1",
    immediate_destination_name: @spec.pad_right(immediate_destination_name, 23),
    immediate_origin_name: @spec.pad_right(immediate_origin_name, 23),
    reference_code: @spec.pad_right(reference_code, 8),
    line_num: 1,
  }
  { header, batches: [], }
}

///|
pub fn FileBuilder::add_batch(
  self : FileBuilder,
  batch : @record.Batch,
) -> FileBuilder {
  self.batches.push(batch)
  self
}

///|
pub fn FileBuilder::build(self : FileBuilder) -> @record.AchFile {
  let numbered : Array[@record.Batch] = []
  for i, b in self.batches {
    numbered.push(renumber_batch(b, i + 1))
  }
  let raw : @record.AchFile = {
    header: self.header,
    batches: numbered,
    control: @record.FileControlKind::Standard({
      batch_count: numbered.length(),
      block_count: 1,
      entry_addenda_count: 0,
      entry_hash: 0L,
      total_debit: 0L,
      total_credit: 0L,
      reserved: @spec.repeat_char(' ', 39),
      line_num: 0,
    }),
    padding_lines: 0,
    total_lines: 0,
  }
  recompute_controls(raw)
}
