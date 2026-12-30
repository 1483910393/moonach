///|
/// Structured parse error carrying 1-based line/column position and diagnostic message.
#derive(Debug, Eq)
pub(all) struct ParseError {
  pos : @spec.Pos
  message : String
}

///|
pub fn ParseError::new(
  line : Int32,
  col : Int32,
  message : String,
) -> ParseError {
  { pos: @spec.Pos::new(line, col), message, }
}

///|
pub fn ParseError::format_human(self : ParseError) -> String {
  "\{self.pos.to_string()}: \{self.message}"
}

///|
/// Severity level for NACHA compliance validation diagnostics.
#derive(Debug, Eq)
pub(all) enum Severity {
  Error
  Warning
}

///|
/// Structured compliance validation finding with rule code, severity, location, and message.
#derive(Debug, Eq)
pub(all) struct ValidationIssue {
  code : String
  severity : Severity
  pos : @spec.Pos
  field : String
  message : String
}

///|
pub fn ValidationIssue::error(
  code : String,
  line : Int32,
  col : Int32,
  field : String,
  message : String,
) -> ValidationIssue {
  { code, severity: Error, pos: @spec.Pos::new(line, col), field, message, }
}

///|
pub fn ValidationIssue::warning(
  code : String,
  line : Int32,
  col : Int32,
  field : String,
  message : String,
) -> ValidationIssue {
  { code, severity: Warning, pos: @spec.Pos::new(line, col), field, message, }
}

///|
/// Batch header variant: either Standard (all non-IAT SEC codes) or IAT.
#derive(Debug, Eq)
pub(all) enum BatchHeaderKind {
  Standard(BatchHeader)
  Iat(IatBatchHeader)
}

///|
pub fn BatchHeaderKind::sec_code(self : BatchHeaderKind) -> String {
  match self {
    Standard(h) => h.sec_code
    Iat(h) => h.sec_code
  }
}

///|
pub fn BatchHeaderKind::service_class_code(self : BatchHeaderKind) -> Int32 {
  match self {
    Standard(h) => h.service_class_code
    Iat(h) => h.service_class_code
  }
}

///|
pub fn BatchHeaderKind::batch_number(self : BatchHeaderKind) -> Int32 {
  match self {
    Standard(h) => h.batch_number
    Iat(h) => h.batch_number
  }
}

///|
pub fn BatchHeaderKind::odfi_identification(self : BatchHeaderKind) -> String {
  match self {
    Standard(h) => h.odfi_identification
    Iat(h) => h.odfi_identification
  }
}

///|
pub fn BatchHeaderKind::company_identification(
  self : BatchHeaderKind,
) -> String {
  match self {
    Standard(h) => h.company_identification
    Iat(h) => h.originator_identification
  }
}

///|
pub fn BatchHeaderKind::originator_status_code(
  self : BatchHeaderKind,
) -> String {
  match self {
    Standard(h) => h.originator_status_code
    Iat(h) => h.originator_status_code
  }
}

///|
pub fn BatchHeaderKind::company_entry_description(
  self : BatchHeaderKind,
) -> String {
  match self {
    Standard(h) => h.company_entry_description
    Iat(h) => h.company_entry_description
  }
}

///|
pub fn BatchHeaderKind::line_num(self : BatchHeaderKind) -> Int32 {
  match self {
    Standard(h) => h.line_num
    Iat(h) => h.line_num
  }
}

///|
pub fn BatchHeaderKind::to_line(self : BatchHeaderKind) -> String {
  match self {
    Standard(h) => h.to_line()
    Iat(h) => h.to_line()
  }
}

///|
/// Batch control variant: either Standard or ADV (20-digit amounts).
#derive(Debug, Eq)
pub(all) enum BatchControlKind {
  Standard(BatchControl)
  Adv(AdvBatchControl)
}

///|
pub fn BatchControlKind::service_class_code(self : BatchControlKind) -> Int32 {
  match self {
    Standard(c) => c.service_class_code
    Adv(c) => c.service_class_code
  }
}

///|
pub fn BatchControlKind::entry_addenda_count(self : BatchControlKind) -> Int32 {
  match self {
    Standard(c) => c.entry_addenda_count
    Adv(c) => c.entry_addenda_count
  }
}

///|
pub fn BatchControlKind::entry_hash(self : BatchControlKind) -> Int64 {
  match self {
    Standard(c) => c.entry_hash
    Adv(c) => c.entry_hash
  }
}

///|
pub fn BatchControlKind::total_debit(self : BatchControlKind) -> Int64 {
  match self {
    Standard(c) => c.total_debit
    Adv(c) => c.total_debit
  }
}

///|
pub fn BatchControlKind::total_credit(self : BatchControlKind) -> Int64 {
  match self {
    Standard(c) => c.total_credit
    Adv(c) => c.total_credit
  }
}

///|
pub fn BatchControlKind::batch_number(self : BatchControlKind) -> Int32 {
  match self {
    Standard(c) => c.batch_number
    Adv(c) => c.batch_number
  }
}

///|
pub fn BatchControlKind::odfi_identification(self : BatchControlKind) -> String {
  match self {
    Standard(c) => c.odfi_identification
    Adv(c) => c.odfi_identification
  }
}

///|
pub fn BatchControlKind::line_num(self : BatchControlKind) -> Int32 {
  match self {
    Standard(c) => c.line_num
    Adv(c) => c.line_num
  }
}

///|
pub fn BatchControlKind::to_line(self : BatchControlKind) -> String {
  match self {
    Standard(c) => c.to_line()
    Adv(c) => c.to_line()
  }
}

///|
/// Entry detail variant: Standard, IAT, or ADV.
#derive(Debug, Eq)
pub(all) enum EntryDetailKind {
  Standard(EntryDetail)
  Iat(IatEntryDetail)
  Adv(AdvEntryDetail)
}

///|
pub fn EntryDetailKind::transaction_code(self : EntryDetailKind) -> Int32 {
  match self {
    Standard(e) => e.transaction_code
    Iat(e) => e.transaction_code
    Adv(e) => e.transaction_code
  }
}

///|
pub fn EntryDetailKind::rdfi_identification(self : EntryDetailKind) -> String {
  match self {
    Standard(e) => e.rdfi_identification
    Iat(e) => e.rdfi_identification
    Adv(e) => e.rdfi_identification
  }
}

///|
pub fn EntryDetailKind::check_digit(self : EntryDetailKind) -> String {
  match self {
    Standard(e) => e.check_digit
    Iat(e) => e.check_digit
    Adv(e) => e.check_digit
  }
}

///|
pub fn EntryDetailKind::amount(self : EntryDetailKind) -> Int64 {
  match self {
    Standard(e) => e.amount
    Iat(e) => e.amount
    Adv(e) => e.amount
  }
}

///|
pub fn EntryDetailKind::addenda_indicator(self : EntryDetailKind) -> Int32 {
  match self {
    Standard(e) => e.addenda_indicator
    Iat(e) => e.addenda_indicator
    Adv(e) => e.addenda_indicator
  }
}

///|
pub fn EntryDetailKind::trace_number(self : EntryDetailKind) -> String {
  match self {
    Standard(e) => e.trace_number
    Iat(e) => e.trace_number
    Adv(e) => e.ach_operator_routing + e.julian_day + e.sequence_number
  }
}

///|
pub fn EntryDetailKind::line_num(self : EntryDetailKind) -> Int32 {
  match self {
    Standard(e) => e.line_num
    Iat(e) => e.line_num
    Adv(e) => e.line_num
  }
}

///|
pub fn EntryDetailKind::to_line(self : EntryDetailKind) -> String {
  match self {
    Standard(e) => e.to_line()
    Iat(e) => e.to_line()
    Adv(e) => e.to_line()
  }
}

///|
/// A single ACH entry detail together with its ordered addenda records.
#derive(Debug, Eq)
pub(all) struct Entry {
  detail : EntryDetailKind
  addenda : Array[Addenda]
}

///|
/// A single ACH batch consisting of header (5), entries (6 + 7*), and control (8).
#derive(Debug, Eq)
pub(all) struct Batch {
  header : BatchHeaderKind
  entries : Array[Entry]
  control : BatchControlKind
}

///|
/// File control variant: Standard (12-digit totals) or ADV (20-digit totals).
#derive(Debug, Eq)
pub(all) enum FileControlKind {
  Standard(FileControl)
  Adv(AdvFileControl)
}

///|
pub fn FileControlKind::batch_count(self : FileControlKind) -> Int32 {
  match self {
    Standard(c) => c.batch_count
    Adv(c) => c.batch_count
  }
}

///|
pub fn FileControlKind::block_count(self : FileControlKind) -> Int32 {
  match self {
    Standard(c) => c.block_count
    Adv(c) => c.block_count
  }
}

///|
pub fn FileControlKind::entry_addenda_count(self : FileControlKind) -> Int32 {
  match self {
    Standard(c) => c.entry_addenda_count
    Adv(c) => c.entry_addenda_count
  }
}

///|
pub fn FileControlKind::entry_hash(self : FileControlKind) -> Int64 {
  match self {
    Standard(c) => c.entry_hash
    Adv(c) => c.entry_hash
  }
}

///|
pub fn FileControlKind::total_debit(self : FileControlKind) -> Int64 {
  match self {
    Standard(c) => c.total_debit
    Adv(c) => c.total_debit
  }
}

///|
pub fn FileControlKind::total_credit(self : FileControlKind) -> Int64 {
  match self {
    Standard(c) => c.total_credit
    Adv(c) => c.total_credit
  }
}

///|
pub fn FileControlKind::line_num(self : FileControlKind) -> Int32 {
  match self {
    Standard(c) => c.line_num
    Adv(c) => c.line_num
  }
}

///|
pub fn FileControlKind::to_line(self : FileControlKind) -> String {
  match self {
    Standard(c) => c.to_line()
    Adv(c) => c.to_line()
  }
}

///|
/// Complete parsed NACHA ACH file representation.
#derive(Debug, Eq)
pub(all) struct AchFile {
  header : FileHeader
  batches : Array[Batch]
  control : FileControlKind
  padding_lines : Int32
  total_lines : Int32
}
