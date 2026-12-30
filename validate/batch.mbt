///|
fn validate_batch(
  batch : @record.Batch,
  issues : Array[@record.ValidationIssue],
) -> (Int32, Int64, Int64, Int64) {
  let hdr = batch.header
  let svc = hdr.service_class_code()
  let parsed_sec = @spec.SecCode::parse(hdr.sec_code())
  validate_batch_dates(hdr, issues)
  validate_batch_header(batch, parsed_sec, issues)
  validate_originator_status(hdr, parsed_sec, issues)
  validate_batch_sec(hdr, parsed_sec, issues)

  let mut b_count = 0
  let mut b_hash = 0L
  let mut b_debit = 0L
  let mut b_credit = 0L
  let seen_traces : Map[String, Bool] = Map([])

  for entry in batch.entries {
    b_count += 1 + entry.addenda.length()
    let detail = entry.detail
    let tx = detail.transaction_code()
    let amt = detail.amount()
    let rdfi = detail.rdfi_identification()

    match @spec.parse_uint64_digits(rdfi) {
      Some(prefix) => b_hash = (b_hash + prefix) % hash_mod
      None => ()
    }
    if @spec.is_debit_tx(tx) {
      b_debit += amt
    } else if @spec.is_credit_tx(tx) {
      b_credit += amt
    }

    validate_transaction(detail, svc, issues)
    validate_entry_fields(entry, seen_traces, issues)
    validate_entry_sec_and_addenda(parsed_sec, entry, issues)
  }

  validate_batch_control(
    batch.control,
    b_count,
    b_hash,
    b_debit,
    b_credit,
    issues,
  )
  (b_count, b_hash, b_debit, b_credit)
}

///|
fn validate_batch_dates(
  hdr : @record.BatchHeaderKind,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let h_line = hdr.line_num()
  let (effective, settlement) = match hdr {
    Standard(h) => (h.effective_entry_date, h.settlement_date)
    Iat(h) => (h.effective_entry_date, h.settlement_date)
  }
  if effective != "      " && !is_valid_yymmdd(effective) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH007", h_line, 70, "effective_entry_date", "Invalid effective entry date (YYMMDD)",
      ),
    )
  }
  if settlement != "   " && !is_valid_julian_day(settlement) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH008", h_line, 76, "settlement_date", "Settlement day must be 001..366 or blank",
      ),
    )
  }
}

///|
fn validate_batch_header(
  batch : @record.Batch,
  parsed_sec : @spec.SecCode?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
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
  validate_batch_identity(batch, issues)
}

///|
fn validate_batch_identity(
  batch : @record.Batch,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let hdr = batch.header
  let ctl = batch.control
  let h_line = hdr.line_num()
  let c_line = ctl.line_num()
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
    (@record.BatchHeaderKind::Iat(ih), _) => validate_iat_header(ih, issues)
    _ => ()
  }
}

///|
fn validate_originator_status(
  hdr : @record.BatchHeaderKind,
  parsed_sec : @spec.SecCode?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let h_line = hdr.line_num()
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
}

///|
fn validate_batch_sec(
  hdr : @record.BatchHeaderKind,
  parsed_sec : @spec.SecCode?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let h_line = hdr.line_num()
  let svc = hdr.service_class_code()
  let (required, rule, label) = match parsed_sec {
    Some(@spec.Tel) => (225, "ACH040", "TEL")
    Some(@spec.Arc)
    | Some(@spec.Boc)
    | Some(@spec.Pop)
    | Some(@spec.Rck)
    | Some(@spec.Xck) => (225, "ACH041", "\{hdr.sec_code()} check-conversion")
    Some(@spec.Cor) => (220, "ACH044", "COR")
    Some(@spec.Adv) => (280, "ACH046", "ADV")
    Some(@spec.Ack) => (220, "ACH050", "ACK")
    Some(@spec.Atx) => (220, "ACH051", "ATX")
    Some(@spec.Cie) => (220, "ACH052", "CIE")
    Some(@spec.Dne) => (220, "ACH053", "DNE")
    Some(@spec.Enr) => (220, "ACH054", "ENR")
    Some(@spec.Trc) => (225, "ACH058", "TRC")
    Some(@spec.Trx) => (225, "ACH059", "TRX")
    _ => return
  }
  if svc != required {
    let suffix = match required {
      220 => " (CreditsOnly)"
      225 => " (DebitsOnly)"
      _ => ""
    }
    issues.push(
      @record.ValidationIssue::error(
        rule,
        h_line,
        2,
        "service_class_code",
        "\{label} batch must use ServiceClassCode \{required}\{suffix}, got \{svc}",
      ),
    )
  }
  let entry_desc = @spec.trim_spaces(hdr.company_entry_description())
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
  if parsed_sec == Some(@spec.Enr) && entry_desc != "AUTOENROLL" {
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

///|
fn validate_batch_control(
  ctl : @record.BatchControlKind,
  b_count : Int32,
  b_hash : Int64,
  b_debit : Int64,
  b_credit : Int64,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let c_line = ctl.line_num()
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
}
