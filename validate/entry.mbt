///|
fn validate_transaction(
  detail : @record.EntryDetailKind,
  svc : Int32,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
  let tx = detail.transaction_code()
  let amt = detail.amount()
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
    if svc == 220 && !@spec.is_credit_tx(tx) {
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
}

///|
fn validate_entry_fields(
  entry : @record.Entry,
  seen_traces : Map[String, Bool],
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let detail = entry.detail
  let e_line = detail.line_num()
  let rdfi = detail.rdfi_identification()
  let routing9 = rdfi + detail.check_digit()
  if rdfi.length() != 8 ||
    detail.check_digit().length() != 1 ||
    !@spec.is_valid_aba_routing(routing9) {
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
}

///|
fn validate_entry_sec_and_addenda(
  sec : @spec.SecCode?,
  entry : @record.Entry,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let detail = entry.detail
  let trace = detail.trace_number()
  let trace_tail7 = @spec.parse_int32_digits(@spec.slice_field(trace, 8, 15))
  // Report intrinsic addenda issues in record order before the SEC rules.
  let summary = validate_common_addenda(sec, entry.addenda, trace_tail7, issues)
  match sec {
    Some(@spec.Web) | Some(@spec.Tel) =>
      validate_web_tel_entry(sec, detail, summary, issues)
    Some(@spec.Ppd) => validate_ppd_entry(detail, summary, issues)
    Some(@spec.Ccd) => validate_ccd_entry(detail, summary, issues)
    Some(@spec.Ctx) =>
      validate_ctx_atx_addenda("CTX", "ACH043", detail, summary, issues)
    Some(@spec.Arc)
    | Some(@spec.Boc)
    | Some(@spec.Pop)
    | Some(@spec.Rck)
    | Some(@spec.Xck) => validate_check_conversion(sec, detail, summary, issues)
    Some(@spec.Ack) | Some(@spec.Atx) =>
      validate_ack_atx_entry(sec, detail, summary, issues)
    Some(@spec.Cie) => validate_cie_entry(detail, summary, issues)
    Some(@spec.Dne) => validate_dne_entry(detail, summary, issues)
    Some(@spec.Enr) => validate_enr_entry(detail, summary, issues)
    Some(@spec.Mte) => validate_mte_entry(detail, summary, issues)
    Some(@spec.Pos) => validate_pos_entry(detail, summary, issues)
    Some(@spec.Shr) => validate_shr_entry(detail, summary, issues)
    Some(@spec.Trc) => validate_trc_entry(detail, summary, issues)
    Some(@spec.Trx) => validate_trx_entry(detail, summary, issues)
    Some(@spec.Cor) => validate_cor_entry(entry, summary, issues)
    Some(@spec.Iat) => validate_iat_entry(entry, trace_tail7, issues)
    Some(@spec.Adv) => validate_adv_entry(entry, issues)
    None => ()
  }
}

///|
fn validate_adv_entry(
  entry : @record.Entry,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let detail = entry.detail
  let e_line = detail.line_num()
  if !entry.addenda.is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH046", e_line, 79, "addenda", "ADV entry does not permit Addenda records",
      ),
    )
  }
  match detail {
    @record.EntryDetailKind::Adv(ae) => {
      if !@spec.is_valid_aba_routing(ae.advice_routing_number) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH046",
            e_line,
            40,
            "advice_routing_number",
            "ADV AdviceRoutingNumber '\{ae.advice_routing_number}' failed 9-digit ABA routing checksum",
          ),
        )
      }
      if !@spec.is_all_digits(ae.ach_operator_routing) ||
        ae.ach_operator_routing.length() != 8 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH046",
            e_line,
            80,
            "ach_operator_routing",
            "ADV ACHOperatorRoutingNumber '\{ae.ach_operator_routing}' must be 8 ASCII digits",
          ),
        )
      }
      if !is_valid_julian_day(ae.julian_day) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH046",
            e_line,
            88,
            "julian_day",
            "ADV JulianDay '\{ae.julian_day}' must be 001-366",
          ),
        )
      }
      let seq_val = @spec.parse_int32_digits(ae.sequence_number).unwrap_or(0)
      if !@spec.is_all_digits(ae.sequence_number) ||
        ae.sequence_number.length() != 4 ||
        seq_val < 1 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH046",
            e_line,
            91,
            "sequence_number",
            "ADV SequenceNumber '\{ae.sequence_number}' must be 0001-9999",
          ),
        )
      }
    }
    _ => ()
  }
}
