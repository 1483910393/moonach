///|
pub using @codec {type FileBuilder, type BatchBuilder}

///|
/// Parse a 94-byte fixed-width NACHA ACH text file into a structured `@record.AchFile`.
pub fn parse(input : String) -> Result[@record.AchFile, @record.ParseError] {
  @codec.parse(input)
}

///|
/// Serialize an `@record.AchFile` into canonical 94-byte NACHA lines padded to 10-line blocks.
pub fn serialize(file : @record.AchFile) -> String {
  @codec.serialize(file)
}

///|
/// Reject unrepresentable amounts, control totals or non-ASCII output records.
/// Run validate separately to check business rules and reconcile control data.
pub fn serialize_checked(
  file : @record.AchFile,
) -> Result[String, @record.ParseError] {
  @codec.serialize_checked(file)
}

///|
/// Validate an `@record.AchFile` against the 2024 NACHA Operating Rules.
pub fn validate(file : @record.AchFile) -> Array[@record.ValidationIssue] {
  @validate.validate(file)
}

///|
/// Recompute all BatchControl and FileControl counts, Entry Hash (mod 10^10),
/// debit/credit totals, and 10-record block counts.
pub fn recompute_controls(file : @record.AchFile) -> @record.AchFile {
  @codec.recompute_controls(file)
}

///|
/// Compute the 9th ABA Routing Transit Number check digit for an 8-digit prefix.
pub fn aba_check_digit(routing8 : String) -> Result[Char, String] {
  @spec.aba_check_digit(routing8)
}

///|
/// Validate a 9-digit ABA Routing Transit Number against the ANSI X9.100-160 checksum.
pub fn is_valid_aba_routing(routing9 : String) -> Bool {
  @spec.is_valid_aba_routing(routing9)
}

///|
/// Look up a NACHA Return Reason Code (R01-R85).
pub fn lookup_return_code(code : String) -> @spec.CodeDescription? {
  @spec.lookup_return_code(code)
}

///|
/// Look up a NACHA Notification of Change / Refused COR code (C01-C13, C61-C69).
pub fn lookup_noc_code(code : String) -> @spec.CodeDescription? {
  @spec.lookup_noc_code(code)
}

///|
/// Export a parsed `@record.AchFile` as lossless structured JSON.
pub fn to_json(file : @record.AchFile) -> String {
  @codec.to_json(file)
}

///|
/// Decode a structured JSON representation back into a `@record.AchFile`.
pub fn from_json(input : String) -> Result[@record.AchFile, @record.ParseError] {
  @codec.from_json(input)
}

///|
/// Validate a parsed `@record.AchFile` and format a compact JSON audit summary.
pub fn summary_json(file : @record.AchFile) -> String {
  let issues = @validate.validate(file)
  @codec.summary_json(file, issues)
}

///|
/// Merge multiple ACH files into a single valid ACH file with recomputed controls.
pub fn merge_files(
  files : Array[@record.AchFile],
) -> Result[@record.AchFile, String] {
  @codec.merge_files(files)
}

///|
/// Consolidate batches with matching header metadata and deduplicate trace numbers.
pub fn flatten_batches(file : @record.AchFile) -> @record.AchFile {
  @codec.flatten_batches(file)
}

///|
/// Split an ACH file into separate valid ACH files grouped by SEC code.
pub fn split_by_sec(file : @record.AchFile) -> Array[(String, @record.AchFile)] {
  @codec.split_by_sec(file)
}
