///|
priv struct AddendaSummary {
  count_02 : Int32
  count_05 : Int32
  has_98 : Bool
  has_99 : Bool
}

///|
fn AddendaSummary::is_return_or_noc(self : AddendaSummary) -> Bool {
  self.has_98 || self.has_99
}

///|
fn validate_common_addenda(
  sec : @spec.SecCode?,
  addenda : Array[@record.Addenda],
  trace_tail7 : Int32?,
  issues : Array[@record.ValidationIssue],
) -> AddendaSummary {
  let mut count_02 = 0
  let mut count_05 = 0
  let mut has_98 = false
  let mut has_99 = false
  let a02_rule = match sec {
    Some(@spec.Mte) => "ACH055"
    Some(@spec.Pos) => "ACH056"
    Some(@spec.Shr) => "ACH057"
    _ => "ACH049"
  }
  for add in addenda {
    match add {
      @record.Addenda::A02(a) => {
        count_02 += 1
        validate_addenda02(a, a02_rule, issues)
      }
      @record.Addenda::A05(a) => {
        count_05 += 1
        validate_addenda05(a, count_05, trace_tail7, issues)
      }
      @record.Addenda::A98(a) => {
        has_98 = true
        validate_addenda98(a, issues)
      }
      @record.Addenda::A99(a) => {
        has_99 = true
        validate_addenda99(a, issues)
      }
      _ => ()
    }
  }
  { count_02, count_05, has_98, has_99, }
}

///|
fn validate_addenda02(
  a : @record.Addenda02,
  a02_rule : String,
  issues : Array[@record.ValidationIssue],
) -> Unit {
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

///|
fn validate_addenda05(
  a : @record.Addenda05,
  seq_05 : Int32,
  trace_tail7 : Int32?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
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

///|
fn validate_addenda98(
  a : @record.Addenda98,
  issues : Array[@record.ValidationIssue],
) -> Unit {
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
  if !@spec.is_all_digits(a.original_trace) || a.original_trace.length() != 15 {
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
  match a.parse_refused_cor() {
    Some(rc) => {
      match @spec.lookup_noc_code(rc.original_change_code) {
        Some(info) if info.category == "noc" => ()
        _ =>
          issues.push(
            @record.ValidationIssue::error(
              "ACH048",
              a.line_num,
              65,
              "original_change_code",
              "Refused COR (\{rc.refused_change_code}) requires valid original NOC code (C01-C13) at positions 65-67, got '\{rc.original_change_code}'",
            ),
          )
      }
      if !@spec.is_all_digits(rc.cor_trace_sequence_number) ||
        rc.cor_trace_sequence_number.length() != 7 {
        issues.push(
          @record.ValidationIssue::error(
            "ACH048",
            a.line_num,
            68,
            "cor_trace_sequence_number",
            "Refused COR (\{rc.refused_change_code}) requires 7-digit COR Trace Sequence Number at positions 68-74",
          ),
        )
      }
    }
    None => ()
  }
}

///|
fn validate_addenda99(
  a : @record.Addenda99,
  issues : Array[@record.ValidationIssue],
) -> Unit {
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
  if !@spec.is_all_digits(a.original_trace) || a.original_trace.length() != 15 {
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
  if a.parse_dishonored() is Some(dr) {
    validate_dishonored_return(dr, a.line_num, issues)
  }
  if a.parse_contested() is Some(cr) {
    validate_contested_return(cr, a.line_num, issues)
  }
}

///|
fn validate_dishonored_return(
  dr : @record.DishonoredReturnInfo,
  line : Int32,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  if !is_valid_julian_day(dr.original_settlement_date) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH047",
        line,
        36,
        "original_settlement_date",
        "Dishonored Return (\{dr.return_code}) OriginalSettlementDate '\{dr.original_settlement_date}' must be Julian day 001-366",
      ),
    )
  }
  if !@spec.is_all_digits(dr.return_trace_number) ||
    dr.return_trace_number.length() != 15 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH047",
        line,
        39,
        "return_trace_number",
        "Dishonored Return (\{dr.return_code}) ReturnTraceNumber must be 15 ASCII digits",
      ),
    )
  }
  if !is_valid_julian_day(dr.return_settlement_date) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH047",
        line,
        54,
        "return_settlement_date",
        "Dishonored Return (\{dr.return_code}) ReturnSettlementDate '\{dr.return_settlement_date}' must be Julian day 001-366",
      ),
    )
  }
  if @spec.lookup_return_code("R" + dr.return_reason_code) is None {
    issues.push(
      @record.ValidationIssue::error(
        "ACH047",
        line,
        57,
        "return_reason_code",
        "Dishonored Return (\{dr.return_code}) ReturnReasonCode '\{dr.return_reason_code}' is invalid",
      ),
    )
  }
}

///|
fn validate_contested_return(
  cr : @record.ContestedReturnInfo,
  line : Int32,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  if !is_valid_julian_day(cr.original_settlement_date) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH047",
        line,
        36,
        "original_settlement_date",
        "Contested Return (\{cr.return_code}) OriginalSettlementDate '\{cr.original_settlement_date}' must be Julian day 001-366",
      ),
    )
  }
  if !@spec.is_all_digits(cr.return_trace_number) ||
    cr.return_trace_number.length() != 15 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH047",
        line,
        39,
        "return_trace_number",
        "Contested Return (\{cr.return_code}) ReturnTraceNumber must be 15 ASCII digits",
      ),
    )
  }
  if !is_valid_julian_day(cr.return_settlement_date) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH047",
        line,
        54,
        "return_settlement_date",
        "Contested Return (\{cr.return_code}) ReturnSettlementDate '\{cr.return_settlement_date}' must be Julian day 001-366",
      ),
    )
  }
  if @spec.lookup_return_code("R" + cr.return_reason_code) is None {
    issues.push(
      @record.ValidationIssue::error(
        "ACH047",
        line,
        57,
        "return_reason_code",
        "Contested Return (\{cr.return_code}) ReturnReasonCode '\{cr.return_reason_code}' is invalid",
      ),
    )
  }
  if !@spec.is_all_digits(cr.dishonored_return_trace) ||
    cr.dishonored_return_trace.length() != 15 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH047",
        line,
        59,
        "dishonored_return_trace",
        "Contested Return (\{cr.return_code}) DishonoredReturnTrace must be 15 ASCII digits",
      ),
    )
  }
  if !is_valid_julian_day(cr.dishonored_return_settlement_date) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH047",
        line,
        74,
        "dishonored_return_settlement_date",
        "Contested Return (\{cr.return_code}) DishonoredReturnSettlementDate '\{cr.dishonored_return_settlement_date}' must be Julian day 001-366",
      ),
    )
  }
  match @spec.lookup_return_code("R" + cr.dishonored_return_reason_code) {
    Some(info) if info.category == "dishonored_return" => ()
    _ =>
      issues.push(
        @record.ValidationIssue::error(
          "ACH047",
          line,
          77,
          "dishonored_return_reason_code",
          "Contested Return (\{cr.return_code}) DishonoredReturnReasonCode '\{cr.dishonored_return_reason_code}' must be a valid dishonored code (61-70)",
        ),
      )
  }
}
