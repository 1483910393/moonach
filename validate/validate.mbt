///|
let hash_mod : Int64 = 10_000_000_000L

///|
/// Run comprehensive 2024 NACHA Operating Rules compliance validation across a parsed ACH file.
pub fn validate(file : @record.AchFile) -> Array[@record.ValidationIssue] {
  let issues : Array[@record.ValidationIssue] = []
  validate_file_header(file.header, issues)
  if file.batches.is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH016", 2, 1, "batches", "An ACH file must contain at least one batch",
      ),
    )
  }
  // Do not run reconciliation with amounts that would overflow.
  if file.check_amounts() is Some(err) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH036",
        err.pos.line,
        err.pos.col,
        "amount",
        err.message,
      ),
    )
    return issues
  }

  let seen_batches : Map[Int32, Bool] = Map([])
  let mut file_entry_addenda = 0
  let mut file_hash = 0L
  let mut file_debit = 0L
  let mut file_credit = 0L
  let mut non_padding_lines = 1 // FileHeader

  for batch in file.batches {
    let bnum = batch.header.batch_number()
    let b_line = batch.header.line_num()
    if bnum <= 0 {
      issues.push(
        @record.ValidationIssue::error(
          "ACH023", b_line, 88, "batch_number", "BatchNumber must be >= 1",
        ),
      )
    } else if seen_batches.contains(bnum) {
      issues.push(
        @record.ValidationIssue::error(
          "ACH023",
          b_line,
          88,
          "batch_number",
          "duplicate BatchNumber \{bnum}",
        ),
      )
    } else {
      seen_batches.set(bnum, true)
    }

    let (b_count, b_hash, b_debit, b_credit) = validate_batch(batch, issues)
    non_padding_lines += 2 + b_count // BatchHeader + entries/addenda + BatchControl
    file_entry_addenda += b_count
    file_hash = (file_hash + b_hash) % hash_mod
    file_debit += b_debit
    file_credit += b_credit
  }

  non_padding_lines += 1 // FileControl
  validate_file_control(
    file, non_padding_lines, file_entry_addenda, file_hash, file_debit, file_credit,
    issues,
  )
  issues
}

///|
fn validate_file_header(
  hdr : @record.FileHeader,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let line = hdr.line_num
  if hdr.priority_code != "01" {
    issues.push(
      @record.ValidationIssue::error(
        "ACH001",
        line,
        2,
        "priority_code",
        "FileHeader PriorityCode must be '01', got '\{hdr.priority_code}'",
      ),
    )
  }
  if hdr.record_size != "094" ||
    hdr.blocking_factor != "10" ||
    hdr.format_code != "1" {
    issues.push(
      @record.ValidationIssue::error(
        "ACH002", line, 35, "format_constants", "FileHeader constants must be RecordSize='094', BlockingFactor='10', FormatCode='1'",
      ),
    )
  }
  let dest = @spec.trim_spaces(hdr.immediate_destination)
  if !@spec.is_valid_aba_routing(dest) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH003",
        line,
        4,
        "immediate_destination",
        "ImmediateDestination '\{dest}' failed 9-digit ABA routing checksum",
      ),
    )
  }
  let orig = @spec.trim_spaces(hdr.immediate_origin)
  let orig_ok = if orig.length() == 9 {
    @spec.is_valid_aba_routing(orig)
  } else if orig.length() == 10 {
    @spec.is_all_digits(orig)
  } else {
    false
  }
  if !orig_ok {
    issues.push(
      @record.ValidationIssue::error(
        "ACH004",
        line,
        14,
        "immediate_origin",
        "ImmediateOrigin '\{orig}' must be a valid 9-digit ABA routing number or 10-digit ID",
      ),
    )
  }
  if !is_valid_yymmdd(hdr.file_creation_date) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH005",
        line,
        24,
        "file_creation_date",
        "FileCreationDate '\{hdr.file_creation_date}' is not valid YYMMDD",
      ),
    )
  }
  if !is_valid_hhmm_or_blank(hdr.file_creation_time) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH005",
        line,
        30,
        "file_creation_time",
        "FileCreationTime '\{hdr.file_creation_time}' is not valid HHMM",
      ),
    )
  }
  if !is_valid_file_id_modifier(hdr.file_id_modifier) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH006",
        line,
        34,
        "file_id_modifier",
        "FileIDModifier '\{hdr.file_id_modifier}' must be uppercase A-Z or 0-9",
      ),
    )
  }
}

///|
fn validate_file_control(
  file : @record.AchFile,
  non_padding_lines : Int32,
  file_entry_addenda : Int32,
  file_hash : Int64,
  file_debit : Int64,
  file_credit : Int64,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let ctl = file.control
  let c_line = ctl.line_num()
  let expected_blocks = (non_padding_lines + @spec.blocking_factor - 1) /
    @spec.blocking_factor

  let has_adv = file.batches.any(fn(batch) { batch.header.sec_code() == "ADV" })
  if (ctl is Adv(_)) != has_adv {
    issues.push(
      @record.ValidationIssue::error(
        "ACH017", c_line, 1, "file_control", "File control layout does not match batch SEC codes",
      ),
    )
  }
  if ctl.batch_count() != file.batches.length() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH010",
        c_line,
        2,
        "batch_count",
        "FileControl BatchCount is \{ctl.batch_count()}, expected \{file.batches.length()}",
      ),
    )
  }
  if ctl.entry_addenda_count() != file_entry_addenda {
    issues.push(
      @record.ValidationIssue::error(
        "ACH011",
        c_line,
        14,
        "entry_addenda_count",
        "FileControl EntryAddendaCount is \{ctl.entry_addenda_count()}, expected \{file_entry_addenda}",
      ),
    )
  }
  if ctl.entry_hash() != file_hash {
    issues.push(
      @record.ValidationIssue::error(
        "ACH012",
        c_line,
        22,
        "entry_hash",
        "FileControl EntryHash is \{ctl.entry_hash()}, expected \{file_hash}",
      ),
    )
  }
  if ctl.total_debit() != file_debit || ctl.total_credit() != file_credit {
    issues.push(
      @record.ValidationIssue::error(
        "ACH013",
        c_line,
        32,
        "totals",
        "FileControl debit/credit (\{ctl.total_debit()}/\{ctl.total_credit()}) does not match computed (\{file_debit}/\{file_credit})",
      ),
    )
  }
  if ctl.block_count() != expected_blocks {
    issues.push(
      @record.ValidationIssue::error(
        "ACH014",
        c_line,
        8,
        "block_count",
        "FileControl BlockCount is \{ctl.block_count()}, expected \{expected_blocks}",
      ),
    )
  }
  if file.padding_lines > 0 && file.total_lines % @spec.blocking_factor != 0 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH015",
        c_line,
        1,
        "blocking_padding",
        "file has \{file.padding_lines} padding line(s) but total line count (\{file.total_lines}) is not a multiple of 10",
      ),
    )
  }
}
