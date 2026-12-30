///|
fn validate_web_tel_entry(
  sec : @spec.SecCode?,
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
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
  if sec == Some(@spec.Web) && summary.count_05 > 1 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH042", e_line, 79, "addenda", "WEB entry permits at most 1 Addenda05 record",
      ),
    )
  }
  if sec == Some(@spec.Tel) && summary.count_05 > 0 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH042", e_line, 79, "addenda", "TEL entry does not permit Addenda05 payment records",
      ),
    )
  }
}

///|
fn validate_ppd_entry(
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
  if @spec.is_zero_dollar_tx(detail.transaction_code()) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH042",
        e_line,
        2,
        "transaction_code",
        "PPD entry does not permit zero-dollar remittance TransactionCode \{detail.transaction_code()}",
      ),
    )
  }
  if summary.count_05 > 1 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH042", e_line, 79, "addenda", "PPD entry permits at most 1 Addenda05 record",
      ),
    )
  }
}

///|
fn validate_ccd_entry(
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
  if summary.count_05 > 1 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH042", e_line, 79, "addenda", "CCD entry permits at most 1 Addenda05 record",
      ),
    )
  }
}

///|
fn validate_ctx_atx_addenda(
  name : String,
  rule : String,
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
  if summary.count_05 > 9999 {
    issues.push(
      @record.ValidationIssue::error(
        rule,
        e_line,
        79,
        "addenda",
        "\{name} entry permits at most 9999 Addenda05 records",
      ),
    )
  }
  if !summary.is_return_or_noc() && summary.count_05 > 0 {
    validate_declared_addenda_count(
      name,
      rule,
      detail,
      summary.count_05,
      issues,
    )
  }
}

///|
fn validate_declared_addenda_count(
  name : String,
  rule : String,
  detail : @record.EntryDetailKind,
  count_05 : Int32,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
  match detail {
    @record.EntryDetailKind::Standard(ed) => {
      let count_str = @spec.slice_field(ed.individual_name, 0, 4)
      match @spec.parse_int32_digits(count_str) {
        Some(declared) if declared == count_05 => ()
        _ =>
          issues.push(
            @record.ValidationIssue::error(
              rule,
              e_line,
              55,
              "number_of_addenda_records",
              "\{name} NumberOfAddendaRecords '\{count_str}' does not match actual Addenda05 count \{count_05}",
            ),
          )
      }
    }
    _ => ()
  }
}

///|
fn validate_check_conversion(
  sec : @spec.SecCode?,
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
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
  if summary.count_05 > 0 && !summary.is_return_or_noc() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH041", e_line, 79, "addenda", "check conversion entry does not permit Addenda05",
      ),
    )
  }
}

///|
fn validate_ack_atx_entry(
  sec : @spec.SecCode?,
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()

  let (name, rule) = if sec == Some(@spec.Ack) {
    ("ACK", "ACH050")
  } else {
    ("ATX", "ACH051")
  }
  let tx = detail.transaction_code()
  if detail.amount() != 0L {
    issues.push(
      @record.ValidationIssue::error(
        rule,
        e_line,
        30,
        "amount",
        "\{name} entry Amount must be 0, got \{detail.amount()}",
      ),
    )
  }
  if tx != 24 && tx != 34 && tx != 21 && tx != 31 {
    issues.push(
      @record.ValidationIssue::error(
        rule,
        e_line,
        2,
        "transaction_code",
        "\{name} entry requires TransactionCode 24/34 (or return 21/31), got \{tx}",
      ),
    )
  }
  if sec == Some(@spec.Atx) {
    validate_ctx_atx_addenda(name, rule, detail, summary, issues)
  } else if summary.count_05 > 1 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH050", e_line, 79, "addenda", "ACK entry permits at most 1 Addenda05 record",
      ),
    )
  }
}

///|
fn validate_cie_entry(
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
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
  if summary.count_05 > 1 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH052", e_line, 79, "addenda", "CIE entry permits at most 1 Addenda05 record",
      ),
    )
  }
}

///|
fn validate_dne_entry(
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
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
  if !summary.is_return_or_noc() && summary.count_05 != 1 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH053", e_line, 79, "addenda", "DNE entry requires exactly 1 Addenda05 record",
      ),
    )
  }
}

///|
fn validate_enr_entry(
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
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
  if tx != 23 && tx != 33 && tx != 21 && tx != 31 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH054",
        e_line,
        2,
        "transaction_code",
        "ENR entry requires TransactionCode 23/33 (prenote credit) or 21/31 (return/NOC), got \{tx}",
      ),
    )
  }
  if !summary.is_return_or_noc() &&
    (summary.count_05 < 1 || summary.count_05 > 9999) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH054", e_line, 79, "addenda", "ENR entry requires 1 to 9999 Addenda05 records",
      ),
    )
  }
}

///|
fn validate_mte_entry(
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
  if !summary.is_return_or_noc() &&
    (summary.count_02 != 1 || summary.count_05 > 0) {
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

///|
fn validate_pos_entry(
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
  if !summary.is_return_or_noc() &&
    (summary.count_02 != 1 || summary.count_05 > 0) {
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

///|
fn validate_shr_entry(
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
  if !summary.is_return_or_noc() &&
    (summary.count_02 != 1 || summary.count_05 > 0) {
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

///|
fn validate_trc_entry(
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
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
  if !summary.is_return_or_noc() &&
    (summary.count_05 > 0 || summary.count_02 > 0) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH058", e_line, 79, "addenda", "TRC entry does not permit Addenda02/Addenda05 records",
      ),
    )
  }
}

///|
fn validate_trx_entry(
  detail : @record.EntryDetailKind,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = detail.line_num()
  if !summary.is_return_or_noc() {
    if summary.count_05 < 1 || summary.count_05 > 9999 {
      issues.push(
        @record.ValidationIssue::error(
          "ACH059", e_line, 79, "addenda", "TRX entry requires 1 to 9999 Addenda05 records",
        ),
      )
    }
    validate_declared_addenda_count(
      "TRX",
      "ACH059",
      detail,
      summary.count_05,
      issues,
    )
  }
}

///|
fn validate_cor_entry(
  entry : @record.Entry,
  summary : AddendaSummary,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let detail = entry.detail
  let e_line = detail.line_num()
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
  if !summary.has_98 || entry.addenda.length() != 1 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH044", e_line, 79, "addenda", "COR entry requires exactly 1 Addenda98 record",
      ),
    )
  }
}
