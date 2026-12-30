///|
let hash_mod : Int64 = 10_000_000_000L

///|
fn is_valid_yymmdd(s : String) -> Bool {
  if !@spec.is_all_digits(s) || s.length() != 6 {
    return false
  }
  let mm = @spec.parse_int32_digits(@spec.slice_field(s, 2, 4)).unwrap_or(0)
  let dd = @spec.parse_int32_digits(@spec.slice_field(s, 4, 6)).unwrap_or(0)
  mm >= 1 && mm <= 12 && dd >= 1 && dd <= 31
}

///|
fn is_valid_mmdd(s : String) -> Bool {
  if !@spec.is_all_digits(s) || s.length() != 4 {
    return false
  }
  let mm = @spec.parse_int32_digits(@spec.slice_field(s, 0, 2)).unwrap_or(0)
  let dd = @spec.parse_int32_digits(@spec.slice_field(s, 2, 4)).unwrap_or(0)
  mm >= 1 && mm <= 12 && dd >= 1 && dd <= 31
}

///|
fn is_valid_hhmm_or_blank(s : String) -> Bool {
  if @spec.trim_spaces(s).is_empty() {
    return true
  }
  if !@spec.is_all_digits(s) || s.length() != 4 {
    return false
  }
  let hh = @spec.parse_int32_digits(@spec.slice_field(s, 0, 2)).unwrap_or(99)
  let mm = @spec.parse_int32_digits(@spec.slice_field(s, 2, 4)).unwrap_or(99)
  hh >= 0 && hh <= 23 && mm >= 0 && mm <= 59
}

///|
fn is_valid_file_id_modifier(s : String) -> Bool {
  let chars = s.to_array()
  if chars.length() != 1 {
    return false
  }
  let ch = chars[0]
  (ch >= 'A' && ch <= 'Z') || (ch >= '0' && ch <= '9')
}

///|
/// Run comprehensive 2024 NACHA Operating Rules compliance validation across a parsed ACH file.
pub fn validate(file : @record.AchFile) -> Array[@record.ValidationIssue] {
  let issues : Array[@record.ValidationIssue] = []
  validate_file_header(file.header, issues)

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
fn validate_batch(
  batch : @record.Batch,
  issues : Array[@record.ValidationIssue],
) -> (Int32, Int64, Int64, Int64) {
  let hdr = batch.header
  let ctl = batch.control
  let h_line = hdr.line_num()
  let c_line = ctl.line_num()
  let svc = hdr.service_class_code()
  let sec_raw = hdr.sec_code()

  if @spec.ServiceClass::parse(svc) is None {
    issues.push(
      @record.ValidationIssue::error(
        "ACH020",
        h_line,
        2,
        "service_class_code",
        "invalid ServiceClassCode \{svc} (expected 200, 220, 225, or 280)",
      ),
    )
  }
  if svc != ctl.service_class_code() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH020",
        c_line,
        2,
        "service_class_code",
        "BatchControl ServiceClassCode \{ctl.service_class_code()} does not match BatchHeader \{svc}",
      ),
    )
  }

  let parsed_sec = @spec.SecCode::parse(sec_raw)
  if parsed_sec is None {
    issues.push(
      @record.ValidationIssue::error(
        "ACH021",
        h_line,
        51,
        "sec_code",
        "unrecognized NACHA SEC code '\{sec_raw}'",
      ),
    )
  }
  let odfi = hdr.odfi_identification()
  if !@spec.is_all_digits(odfi) || odfi.length() != 8 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH022",
        h_line,
        80,
        "odfi_identification",
        "ODFIIdentification '\{odfi}' must be 8 ASCII digits",
      ),
    )
  }
  if odfi != ctl.odfi_identification() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH022",
        c_line,
        80,
        "odfi_identification",
        "BatchControl ODFIIdentification '\{ctl.odfi_identification()}' does not match BatchHeader '\{odfi}'",
      ),
    )
  }
  if hdr.batch_number() != ctl.batch_number() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH023",
        c_line,
        88,
        "batch_number",
        "BatchControl BatchNumber \{ctl.batch_number()} does not match BatchHeader \{hdr.batch_number()}",
      ),
    )
  }
  if batch.entries.is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH024", h_line, 1, "entries", "batch must contain at least one EntryDetail record",
      ),
    )
  }

  // Standard BatchControl company_identification match (non-IAT, non-ADV)
  match (hdr, ctl) {
    (
      @record.BatchHeaderKind::Standard(bh),
      @record.BatchControlKind::Standard(bc),
    ) =>
      if bh.company_identification != bc.company_identification {
        issues.push(
          @record.ValidationIssue::error(
            "ACH028", c_line, 45, "company_identification", "BatchControl CompanyIdentification does not match BatchHeader",
          ),
        )
      }
    (@record.BatchHeaderKind::Iat(ih), _) => {
      let fxi = ih.foreign_exchange_indicator
      if fxi != "FV" && fxi != "VF" && fxi != "FF" {
        issues.push(
          @record.ValidationIssue::error(
            "ACH045",
            h_line,
            21,
            "foreign_exchange_indicator",
            "IAT ForeignExchangeIndicator must be 'FV', 'VF', or 'FF', got '\{fxi}'",
          ),
        )
      }
    }
    _ => ()
  }

  // OriginatorStatusCode compliance (0 = ADV operator only, 1 = DFI, 2 = Federal Gov)
  let orig_stat = hdr.originator_status_code()
  match parsed_sec {
    Some(@spec.Adv) =>
      if orig_stat != "0" {
        issues.push(
          @record.ValidationIssue::error(
            "ACH029",
            h_line,
            79,
            "originator_status_code",
            "ADV batch requires OriginatorStatusCode '0', got '\{orig_stat}'",
          ),
        )
      }
    Some(@spec.Dne) =>
      if orig_stat != "2" {
        issues.push(
          @record.ValidationIssue::error(
            "ACH053",
            h_line,
            79,
            "originator_status_code",
            "DNE batch requires OriginatorStatusCode '2' (Federal Government), got '\{orig_stat}'",
          ),
        )
      }
    _ =>
      if orig_stat != "1" && orig_stat != "2" {
        issues.push(
          @record.ValidationIssue::error(
            "ACH029",
            h_line,
            79,
            "originator_status_code",
            "non-ADV batch requires OriginatorStatusCode '1' or '2', got '\{orig_stat}'",
          ),
        )
      }
  }

  let entry_desc = @spec.trim_spaces(hdr.company_entry_description())

  // SEC-level batch header constraints
  match parsed_sec {
    Some(@spec.Tel) =>
      if svc != 225 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH040",
            h_line,
            2,
            "service_class_code",
            "TEL batch must use ServiceClassCode 225 (DebitsOnly), got \{svc}",
          ),
        )
      }
    Some(@spec.Arc)
    | Some(@spec.Boc)
    | Some(@spec.Pop)
    | Some(@spec.Rck)
    | Some(@spec.Xck) => {
      if svc != 225 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH041",
            h_line,
            2,
            "service_class_code",
            "\{sec_raw} check-conversion batch must use ServiceClassCode 225 (DebitsOnly), got \{svc}",
          ),
        )
      }
      if parsed_sec == Some(@spec.Rck) && entry_desc != "REDEPCHECK" {
        issues.push(
          @record.ValidationIssue::error(
            "ACH041",
            h_line,
            54,
            "company_entry_description",
            "RCK batch requires CompanyEntryDescription 'REDEPCHECK', got '\{entry_desc}'",
          ),
        )
      }
    }
    Some(@spec.Cor) =>
      if svc != 220 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH044",
            h_line,
            2,
            "service_class_code",
            "COR batch must use ServiceClassCode 220 (CreditsOnly), got \{svc}",
          ),
        )
      }
    Some(@spec.Adv) =>
      if svc != 280 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH046",
            h_line,
            2,
            "service_class_code",
            "ADV batch must use ServiceClassCode 280, got \{svc}",
          ),
        )
      }
    Some(@spec.Ack) =>
      if svc != 220 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH050",
            h_line,
            2,
            "service_class_code",
            "ACK batch must use ServiceClassCode 220 (CreditsOnly), got \{svc}",
          ),
        )
      }
    Some(@spec.Atx) =>
      if svc != 220 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH051",
            h_line,
            2,
            "service_class_code",
            "ATX batch must use ServiceClassCode 220 (CreditsOnly), got \{svc}",
          ),
        )
      }
    Some(@spec.Cie) =>
      if svc != 220 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH052",
            h_line,
            2,
            "service_class_code",
            "CIE batch must use ServiceClassCode 220 (CreditsOnly), got \{svc}",
          ),
        )
      }
    Some(@spec.Dne) =>
      if svc != 220 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH053",
            h_line,
            2,
            "service_class_code",
            "DNE batch must use ServiceClassCode 220 (CreditsOnly), got \{svc}",
          ),
        )
      }
    Some(@spec.Enr) => {
      if svc != 220 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH054",
            h_line,
            2,
            "service_class_code",
            "ENR batch must use ServiceClassCode 220 (CreditsOnly), got \{svc}",
          ),
        )
      }
      if entry_desc != "AUTOENROLL" {
        issues.push(
          @record.ValidationIssue::error(
            "ACH054",
            h_line,
            54,
            "company_entry_description",
            "ENR batch requires CompanyEntryDescription 'AUTOENROLL', got '\{entry_desc}'",
          ),
        )
      }
    }
    Some(@spec.Trc) =>
      if svc != 225 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH058",
            h_line,
            2,
            "service_class_code",
            "TRC batch must use ServiceClassCode 225 (DebitsOnly), got \{svc}",
          ),
        )
      }
    Some(@spec.Trx) =>
      if svc != 225 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH059",
            h_line,
            2,
            "service_class_code",
            "TRX batch must use ServiceClassCode 225 (DebitsOnly), got \{svc}",
          ),
        )
      }
    _ => ()
  }

  let mut b_count = 0
  let mut b_hash = 0L
  let mut b_debit = 0L
  let mut b_credit = 0L
  let seen_traces : Map[String, Bool] = Map([])

  for entry in batch.entries {
    b_count += 1 + entry.addenda.length()
    let detail = entry.detail
    let e_line = detail.line_num()
    let tx = detail.transaction_code()
    let amt = detail.amount()
    let rdfi = detail.rdfi_identification()
    let routing9 = rdfi + detail.check_digit()

    match @spec.parse_uint64_digits(rdfi) {
      Some(prefix) => b_hash = (b_hash + prefix) % hash_mod
      None => ()
    }
    if @spec.is_debit_tx(tx) {
      b_debit += amt
    } else if @spec.is_credit_tx(tx) {
      b_credit += amt
    }

    if @spec.lookup_transaction_code(tx) is None {
      issues.push(
        @record.ValidationIssue::error(
          "ACH030",
          e_line,
          2,
          "transaction_code",
          "invalid NACHA TransactionCode \{tx}",
        ),
      )
    } else {
      // Service Class vs Transaction Code direction
      // Note: ENR batches use ServiceClass 220 while permitting zero-dollar debit enrollment codes 27/37.
      let enr_debit_enrollment = parsed_sec == Some(@spec.Enr) &&
        (tx == 27 || tx == 37 || tx == 26 || tx == 36)
      if svc == 220 && !@spec.is_credit_tx(tx) && !enr_debit_enrollment {
        issues.push(
          @record.ValidationIssue::error(
            "ACH031",
            e_line,
            2,
            "transaction_code",
            "debit TransactionCode \{tx} not permitted in ServiceClass 220 (CreditsOnly)",
          ),
        )
      } else if svc == 225 && !@spec.is_debit_tx(tx) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH031",
            e_line,
            2,
            "transaction_code",
            "credit TransactionCode \{tx} not permitted in ServiceClass 225 (DebitsOnly)",
          ),
        )
      } else if svc == 280 && !@spec.is_adv_tx(tx) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH031",
            e_line,
            2,
            "transaction_code",
            "non-ADV TransactionCode \{tx} not permitted in ServiceClass 280",
          ),
        )
      } else if svc != 280 && @spec.is_adv_tx(tx) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH031",
            e_line,
            2,
            "transaction_code",
            "ADV TransactionCode \{tx} only permitted in ServiceClass 280",
          ),
        )
      }
      if (@spec.is_prenote_tx(tx) || @spec.is_zero_dollar_tx(tx)) && amt != 0L {
        issues.push(
          @record.ValidationIssue::error(
            "ACH033",
            e_line,
            30,
            "amount",
            "prenote/zero-dollar TransactionCode \{tx} requires Amount == 0, got \{amt}",
          ),
        )
      }
    }

    if !@spec.is_valid_aba_routing(routing9) {
      issues.push(
        @record.ValidationIssue::error(
          "ACH032",
          e_line,
          4,
          "rdfi_routing",
          "RDFI routing number '\{routing9}' failed ABA check digit validation",
        ),
      )
    }

    let expected_ind = if entry.addenda.is_empty() { 0 } else { 1 }
    if detail.addenda_indicator() != expected_ind {
      issues.push(
        @record.ValidationIssue::error(
          "ACH034",
          e_line,
          79,
          "addenda_indicator",
          "AddendaIndicator is \{detail.addenda_indicator()} but entry has \{entry.addenda.length()} addenda record(s)",
        ),
      )
    }

    let trace = detail.trace_number()
    if !@spec.is_all_digits(trace) || trace.length() != 15 {
      issues.push(
        @record.ValidationIssue::error(
          "ACH035",
          e_line,
          80,
          "trace_number",
          "TraceNumber '\{trace}' must be 15 ASCII digits",
        ),
      )
    } else if seen_traces.contains(trace) {
      issues.push(
        @record.ValidationIssue::error(
          "ACH035",
          e_line,
          80,
          "trace_number",
          "duplicate TraceNumber '\{trace}' within batch",
        ),
      )
    } else {
      seen_traces.set(trace, true)
    }

    validate_entry_sec_and_addenda(parsed_sec, entry, issues)
  }

  // BatchControl reconciliation
  if ctl.entry_addenda_count() != b_count {
    issues.push(
      @record.ValidationIssue::error(
        "ACH025",
        c_line,
        5,
        "entry_addenda_count",
        "BatchControl EntryAddendaCount is \{ctl.entry_addenda_count()}, expected \{b_count}",
      ),
    )
  }
  if ctl.entry_hash() != b_hash {
    issues.push(
      @record.ValidationIssue::error(
        "ACH026",
        c_line,
        11,
        "entry_hash",
        "BatchControl EntryHash is \{ctl.entry_hash()}, expected \{b_hash}",
      ),
    )
  }
  if ctl.total_debit() != b_debit || ctl.total_credit() != b_credit {
    issues.push(
      @record.ValidationIssue::error(
        "ACH027",
        c_line,
        21,
        "totals",
        "BatchControl debit/credit (\{ctl.total_debit()}/\{ctl.total_credit()}) does not match computed (\{b_debit}/\{b_credit})",
      ),
    )
  }

  (b_count, b_hash, b_debit, b_credit)
}

///|
fn validate_entry_sec_and_addenda(
  sec : @spec.SecCode?,
  entry : @record.Entry,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let detail = entry.detail
  let e_line = detail.line_num()
  let trace = detail.trace_number()
  let trace_tail7 = @spec.parse_int32_digits(@spec.slice_field(trace, 8, 15))

  // Check Addenda02 / Addenda05 / Addenda98 / Addenda99 intrinsic fields first
  let mut count_02 = 0
  let mut count_05 = 0
  let mut has_98 = false
  let mut has_99 = false
  let mut seq_05 = 0
  let a02_rule = match sec {
    Some(@spec.Mte) => "ACH055"
    Some(@spec.Pos) => "ACH056"
    Some(@spec.Shr) => "ACH057"
    _ => "ACH049"
  }
  for add in entry.addenda {
    match add {
      @record.Addenda::A02(a) => {
        count_02 += 1
        if @spec.trim_spaces(a.terminal_id_code).is_empty() {
          issues.push(
            @record.ValidationIssue::error(
              a02_rule,
              a.line_num,
              14,
              "terminal_id_code",
              "Addenda02 TerminalIdentificationCode must not be blank",
            ),
          )
        }
        if @spec.trim_spaces(a.transaction_serial).is_empty() {
          issues.push(
            @record.ValidationIssue::error(
              a02_rule,
              a.line_num,
              20,
              "transaction_serial",
              "Addenda02 TransactionSerialNumber must not be blank",
            ),
          )
        }
        if !is_valid_mmdd(a.transaction_date) {
          issues.push(
            @record.ValidationIssue::error(
              a02_rule,
              a.line_num,
              26,
              "transaction_date",
              "Addenda02 TransactionDate '\{a.transaction_date}' is not valid MMDD",
            ),
          )
        }
        if @spec.trim_spaces(a.terminal_location).is_empty() {
          issues.push(
            @record.ValidationIssue::error(
              a02_rule,
              a.line_num,
              36,
              "terminal_location",
              "Addenda02 TerminalLocation must not be blank",
            ),
          )
        }
        if @spec.trim_spaces(a.terminal_city).is_empty() {
          issues.push(
            @record.ValidationIssue::error(
              a02_rule,
              a.line_num,
              63,
              "terminal_city",
              "Addenda02 TerminalCity must not be blank",
            ),
          )
        }
        if !@spec.is_valid_us_state(a.terminal_state) {
          issues.push(
            @record.ValidationIssue::error(
              a02_rule,
              a.line_num,
              78,
              "terminal_state",
              "Addenda02 TerminalState '\{a.terminal_state}' is not a valid US state/territory code",
            ),
          )
        }
        if !@spec.is_all_digits(a.trace_number) || a.trace_number.length() != 15 {
          issues.push(
            @record.ValidationIssue::error(
              a02_rule,
              a.line_num,
              80,
              "trace_number",
              "Addenda02 TraceNumber must be 15 ASCII digits",
            ),
          )
        }
      }
      @record.Addenda::A05(a) => {
        count_05 += 1
        seq_05 += 1
        if a.sequence_number != seq_05 {
          issues.push(
            @record.ValidationIssue::error(
              "ACH049",
              a.line_num,
              84,
              "sequence_number",
              "Addenda05 SequenceNumber is \{a.sequence_number}, expected \{seq_05}",
            ),
          )
        }
        match trace_tail7 {
          Some(expected_tail) if a.entry_detail_sequence != expected_tail =>
            issues.push(
              @record.ValidationIssue::error(
                "ACH049",
                a.line_num,
                88,
                "entry_detail_sequence",
                "Addenda05 EntryDetailSequence \{a.entry_detail_sequence} does not match TraceNumber suffix \{expected_tail}",
              ),
            )
          _ => ()
        }
      }
      @record.Addenda::A98(a) => {
        has_98 = true
        if @spec.lookup_noc_code(a.change_code) is None {
          issues.push(
            @record.ValidationIssue::error(
              "ACH048",
              a.line_num,
              4,
              "change_code",
              "invalid NACHA NOC ChangeCode '\{a.change_code}'",
            ),
          )
        }
        if !@spec.is_all_digits(a.original_trace) ||
          a.original_trace.length() != 15 {
          issues.push(
            @record.ValidationIssue::error(
              "ACH048",
              a.line_num,
              7,
              "original_trace",
              "Addenda98 OriginalTrace must be 15 ASCII digits",
            ),
          )
        }
        if !@spec.is_all_digits(a.original_dfi) || a.original_dfi.length() != 8 {
          issues.push(
            @record.ValidationIssue::error(
              "ACH048",
              a.line_num,
              28,
              "original_dfi",
              "Addenda98 OriginalDFI must be 8 ASCII digits",
            ),
          )
        }
        if @spec.trim_spaces(a.corrected_data).is_empty() {
          issues.push(
            @record.ValidationIssue::error(
              "ACH048",
              a.line_num,
              36,
              "corrected_data",
              "Addenda98 CorrectedData must not be blank",
            ),
          )
        }
      }
      @record.Addenda::A99(a) => {
        has_99 = true
        if @spec.lookup_return_code(a.return_code) is None {
          issues.push(
            @record.ValidationIssue::error(
              "ACH047",
              a.line_num,
              4,
              "return_code",
              "invalid NACHA ReturnCode '\{a.return_code}'",
            ),
          )
        }
        if !@spec.is_all_digits(a.original_trace) ||
          a.original_trace.length() != 15 {
          issues.push(
            @record.ValidationIssue::error(
              "ACH047",
              a.line_num,
              7,
              "original_trace",
              "Addenda99 OriginalTrace must be 15 ASCII digits",
            ),
          )
        }
        if !@spec.is_all_digits(a.original_dfi) || a.original_dfi.length() != 8 {
          issues.push(
            @record.ValidationIssue::error(
              "ACH047",
              a.line_num,
              28,
              "original_dfi",
              "Addenda99 OriginalDFI must be 8 ASCII digits",
            ),
          )
        }
      }
      _ => ()
    }
  }

  match sec {
    Some(@spec.Web) | Some(@spec.Tel) => {
      match detail {
        @record.EntryDetailKind::Standard(ed) => {
          let ptc = @spec.trim_spaces(ed.discretionary_data)
          if ptc != "S" && ptc != "R" {
            if sec == Some(@spec.Tel) {
              issues.push(
                @record.ValidationIssue::error(
                  "ACH040",
                  e_line,
                  77,
                  "payment_type_code",
                  "TEL PaymentTypeCode must be 'S' (Single) or 'R' (Recurring), got '\{ptc}'",
                ),
              )
            } else if !ptc.is_empty() {
              issues.push(
                @record.ValidationIssue::warning(
                  "ACH040",
                  e_line,
                  77,
                  "payment_type_code",
                  "non-standard WEB PaymentTypeCode '\{ptc}' (expected 'S' or 'R' for consumer debits)",
                ),
              )
            }
          }
        }
        _ => ()
      }
      if sec == Some(@spec.Web) && count_05 > 1 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH042", e_line, 79, "addenda", "WEB entry permits at most 1 Addenda05 record",
          ),
        )
      }
      if sec == Some(@spec.Tel) && count_05 > 0 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH042", e_line, 79, "addenda", "TEL entry does not permit Addenda05 payment records",
          ),
        )
      }
    }
    Some(@spec.Ppd) | Some(@spec.Ccd) =>
      if count_05 > 1 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH042", e_line, 79, "addenda", "PPD/CCD entry permits at most 1 Addenda05 record",
          ),
        )
      }
    Some(@spec.Ctx) => {
      if count_05 > 9999 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH043", e_line, 79, "addenda", "CTX entry permits at most 9999 Addenda05 records",
          ),
        )
      }
      if !has_98 && !has_99 && count_05 > 0 {
        match detail {
          @record.EntryDetailKind::Standard(ed) => {
            let count_str = @spec.slice_field(ed.individual_name, 0, 4)
            match @spec.parse_int32_digits(count_str) {
              Some(declared) if declared == count_05 => ()
              _ =>
                issues.push(
                  @record.ValidationIssue::error(
                    "ACH043",
                    e_line,
                    55,
                    "number_of_addenda_records",
                    "CTX NumberOfAddendaRecords '\{count_str}' does not match actual Addenda05 count \{count_05}",
                  ),
                )
            }
          }
          _ => ()
        }
      }
    }
    Some(@spec.Arc)
    | Some(@spec.Boc)
    | Some(@spec.Pop)
    | Some(@spec.Rck)
    | Some(@spec.Xck) => {
      match detail {
        @record.EntryDetailKind::Standard(ed) => {
          if @spec.trim_spaces(ed.identification_number).is_empty() {
            issues.push(
              @record.ValidationIssue::error(
                "ACH041", e_line, 40, "check_serial_number", "check conversion entry requires non-blank Check Serial Number",
              ),
            )
          }
          if (sec == Some(@spec.Rck) || sec == Some(@spec.Xck)) &&
            ed.amount > 250_000L {
            issues.push(
              @record.ValidationIssue::error(
                "ACH041",
                e_line,
                30,
                "amount",
                "RCK/XCK entry amount (\{ed.amount} cents) exceeds $2,500.00 NACHA limit",
              ),
            )
          } else if (
              sec == Some(@spec.Arc) ||
              sec == Some(@spec.Boc) ||
              sec == Some(@spec.Pop)
            ) &&
            ed.amount > 2_500_000L {
            issues.push(
              @record.ValidationIssue::error(
                "ACH041",
                e_line,
                30,
                "amount",
                "ARC/BOC/POP entry amount (\{ed.amount} cents) exceeds $25,000.00 NACHA limit",
              ),
            )
          }
        }
        _ => ()
      }
      if count_05 > 0 && !has_98 && !has_99 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH041", e_line, 79, "addenda", "check conversion entry does not permit Addenda05",
          ),
        )
      }
    }
    Some(@spec.Ack) => {
      let tx = detail.transaction_code()
      if detail.amount() != 0L {
        issues.push(
          @record.ValidationIssue::error(
            "ACH050",
            e_line,
            30,
            "amount",
            "ACK entry Amount must be 0, got \{detail.amount()}",
          ),
        )
      }
      if tx != 24 && tx != 34 && tx != 21 && tx != 31 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH050",
            e_line,
            2,
            "transaction_code",
            "ACK entry requires TransactionCode 24/34 (or return 21/31), got \{tx}",
          ),
        )
      }
      if count_05 > 1 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH050", e_line, 79, "addenda", "ACK entry permits at most 1 Addenda05 record",
          ),
        )
      }
    }
    Some(@spec.Atx) => {
      let tx = detail.transaction_code()
      if detail.amount() != 0L {
        issues.push(
          @record.ValidationIssue::error(
            "ACH051",
            e_line,
            30,
            "amount",
            "ATX entry Amount must be 0, got \{detail.amount()}",
          ),
        )
      }
      if tx != 24 && tx != 34 && tx != 21 && tx != 31 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH051",
            e_line,
            2,
            "transaction_code",
            "ATX entry requires TransactionCode 24/34 (or return 21/31), got \{tx}",
          ),
        )
      }
      if count_05 > 9999 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH051", e_line, 79, "addenda", "ATX entry permits at most 9999 Addenda05 records",
          ),
        )
      }
      if !has_98 && !has_99 && count_05 > 0 {
        match detail {
          @record.EntryDetailKind::Standard(ed) => {
            let count_str = @spec.slice_field(ed.individual_name, 0, 4)
            match @spec.parse_int32_digits(count_str) {
              Some(declared) if declared == count_05 => ()
              _ =>
                issues.push(
                  @record.ValidationIssue::error(
                    "ACH051",
                    e_line,
                    55,
                    "number_of_addenda_records",
                    "ATX NumberOfAddendaRecords '\{count_str}' does not match actual Addenda05 count \{count_05}",
                  ),
                )
            }
          }
          _ => ()
        }
      }
    }
    Some(@spec.Cie) => {
      let tx = detail.transaction_code()
      if !@spec.is_credit_tx(tx) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH052",
            e_line,
            2,
            "transaction_code",
            "CIE entry requires a credit TransactionCode, got \{tx}",
          ),
        )
      }
      if count_05 > 1 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH052", e_line, 79, "addenda", "CIE entry permits at most 1 Addenda05 record",
          ),
        )
      }
    }
    Some(@spec.Dne) => {
      let tx = detail.transaction_code()
      if detail.amount() != 0L {
        issues.push(
          @record.ValidationIssue::error(
            "ACH053",
            e_line,
            30,
            "amount",
            "DNE entry Amount must be 0, got \{detail.amount()}",
          ),
        )
      }
      if tx != 21 && tx != 23 && tx != 31 && tx != 33 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH053",
            e_line,
            2,
            "transaction_code",
            "DNE entry requires TransactionCode 21/23/31/33, got \{tx}",
          ),
        )
      }
      if !has_98 && !has_99 && count_05 != 1 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH053", e_line, 79, "addenda", "DNE entry requires exactly 1 Addenda05 record",
          ),
        )
      }
    }
    Some(@spec.Enr) => {
      let tx = detail.transaction_code()
      if detail.amount() != 0L {
        issues.push(
          @record.ValidationIssue::error(
            "ACH054",
            e_line,
            30,
            "amount",
            "ENR entry Amount must be 0, got \{detail.amount()}",
          ),
        )
      }
      if tx != 22 &&
        tx != 27 &&
        tx != 32 &&
        tx != 37 &&
        tx != 21 &&
        tx != 26 &&
        tx != 31 &&
        tx != 36 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH054",
            e_line,
            2,
            "transaction_code",
            "ENR entry requires TransactionCode 22/27/32/37 (or return 21/26/31/36), got \{tx}",
          ),
        )
      }
      if !has_98 && !has_99 && (count_05 < 1 || count_05 > 9999) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH054", e_line, 79, "addenda", "ENR entry requires 1 to 9999 Addenda05 records",
          ),
        )
      }
    }
    Some(@spec.Mte) => {
      if !has_98 && !has_99 && (count_02 != 1 || count_05 > 0) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH055", e_line, 79, "addenda", "MTE entry requires exactly 1 Addenda02 record",
          ),
        )
      }
      match detail {
        @record.EntryDetailKind::Standard(ed) =>
          if @spec.trim_spaces(ed.individual_name).is_empty() {
            issues.push(
              @record.ValidationIssue::error(
                "ACH055", e_line, 55, "individual_name", "MTE entry requires non-blank IndividualName",
              ),
            )
          }
        _ => ()
      }
    }
    Some(@spec.Pos) => {
      if !has_98 && !has_99 && (count_02 != 1 || count_05 > 0) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH056", e_line, 79, "addenda", "POS entry requires exactly 1 Addenda02 record",
          ),
        )
      }
      match detail {
        @record.EntryDetailKind::Standard(ed) =>
          if !@spec.is_valid_card_tx_type(ed.discretionary_data) {
            issues.push(
              @record.ValidationIssue::error(
                "ACH056",
                e_line,
                77,
                "card_transaction_type",
                "POS CardTransactionTypeCode '\{ed.discretionary_data}' is invalid",
              ),
            )
          }
        _ => ()
      }
    }
    Some(@spec.Shr) => {
      if !has_98 && !has_99 && (count_02 != 1 || count_05 > 0) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH057", e_line, 79, "addenda", "SHR entry requires exactly 1 Addenda02 record",
          ),
        )
      }
      match detail {
        @record.EntryDetailKind::Standard(ed) => {
          if !@spec.is_valid_card_tx_type(ed.discretionary_data) {
            issues.push(
              @record.ValidationIssue::error(
                "ACH057",
                e_line,
                77,
                "card_transaction_type",
                "SHR CardTransactionTypeCode '\{ed.discretionary_data}' is invalid",
              ),
            )
          }
          if @spec.trim_spaces(ed.identification_number).is_empty() {
            issues.push(
              @record.ValidationIssue::error(
                "ACH057", e_line, 40, "identification_number", "SHR entry requires non-blank CardExpirationDate/DocumentReference",
              ),
            )
          }
        }
        _ => ()
      }
    }
    Some(@spec.Trc) => {
      match detail {
        @record.EntryDetailKind::Standard(ed) =>
          if @spec.trim_spaces(ed.identification_number).is_empty() {
            issues.push(
              @record.ValidationIssue::error(
                "ACH058", e_line, 40, "check_serial_number", "TRC entry requires non-blank Check Serial Number",
              ),
            )
          }
        _ => ()
      }
      if !has_98 && !has_99 && (count_05 > 0 || count_02 > 0) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH058", e_line, 79, "addenda", "TRC entry does not permit Addenda02/Addenda05 records",
          ),
        )
      }
    }
    Some(@spec.Trx) =>
      if !has_98 && !has_99 {
        if count_05 < 1 || count_05 > 9999 {
          issues.push(
            @record.ValidationIssue::error(
              "ACH059", e_line, 79, "addenda", "TRX entry requires 1 to 9999 Addenda05 records",
            ),
          )
        }
        match detail {
          @record.EntryDetailKind::Standard(ed) => {
            let count_str = @spec.slice_field(ed.individual_name, 0, 4)
            match @spec.parse_int32_digits(count_str) {
              Some(declared) if declared == count_05 => ()
              _ =>
                issues.push(
                  @record.ValidationIssue::error(
                    "ACH059",
                    e_line,
                    55,
                    "number_of_addenda_records",
                    "TRX NumberOfAddendaRecords '\{count_str}' does not match actual Addenda05 count \{count_05}",
                  ),
                )
            }
          }
          _ => ()
        }
      }
    Some(@spec.Cor) => {
      if detail.amount() != 0L {
        issues.push(
          @record.ValidationIssue::error(
            "ACH044",
            e_line,
            30,
            "amount",
            "COR entry Amount must be 0, got \{detail.amount()}",
          ),
        )
      }
      if !@spec.is_return_or_noc_tx(detail.transaction_code()) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH044",
            e_line,
            2,
            "transaction_code",
            "COR entry requires NOC TransactionCode (21/26/31/36/41/46/51), got \{detail.transaction_code()}",
          ),
        )
      }
      if !has_98 || entry.addenda.length() != 1 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH044", e_line, 79, "addenda", "COR entry requires exactly 1 Addenda98 record",
          ),
        )
      }
    }
    Some(@spec.Iat) => {
      match detail {
        @record.EntryDetailKind::Iat(ie) =>
          if ie.addenda_records_count != entry.addenda.length() {
            issues.push(
              @record.ValidationIssue::error(
                "ACH045",
                e_line,
                13,
                "addenda_records_count",
                "IAT EntryDetail AddendaRecords is \{ie.addenda_records_count}, actual count is \{entry.addenda.length()}",
              ),
            )
          }
        _ => ()
      }
      let mut has10 = false
      let mut has11 = false
      let mut has12 = false
      let mut has13 = false
      let mut has14 = false
      let mut has15 = false
      let mut has16 = false
      let mut count17 = 0
      let mut count18 = 0
      for add in entry.addenda {
        match add {
          @record.Addenda::A10(_) => has10 = true
          @record.Addenda::A11(_) => has11 = true
          @record.Addenda::A12(_) => has12 = true
          @record.Addenda::A13(_) => has13 = true
          @record.Addenda::A14(_) => has14 = true
          @record.Addenda::A15(_) => has15 = true
          @record.Addenda::A16(_) => has16 = true
          @record.Addenda::A17(_) => count17 += 1
          @record.Addenda::A18(_) => count18 += 1
          @record.Addenda::A98(_) | @record.Addenda::A99(_) => ()
          _ =>
            issues.push(
              @record.ValidationIssue::error(
                "ACH045",
                add.line_num(),
                2,
                "addenda",
                "Addenda type '\{add.type_code()}' is not valid inside an IAT entry",
              ),
            )
        }
      }
      if !(has10 && has11 && has12 && has13 && has14 && has15 && has16) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH045", e_line, 79, "addenda", "IAT entry requires all 7 mandatory Addenda records (10, 11, 12, 13, 14, 15, 16)",
          ),
        )
      }
      if count17 > 2 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH045", e_line, 79, "addenda", "IAT entry permits at most 2 Addenda17 remittance records",
          ),
        )
      }
      if count18 > 5 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH045", e_line, 79, "addenda", "IAT entry permits at most 5 Addenda18 correspondent bank records",
          ),
        )
      }
    }
    Some(@spec.Adv) =>
      if !entry.addenda.is_empty() {
        issues.push(
          @record.ValidationIssue::error(
            "ACH046", e_line, 79, "addenda", "ADV entry does not permit Addenda records",
          ),
        )
      }
    _ => ()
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
