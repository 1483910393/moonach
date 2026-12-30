///|
fn has_iat_delimiters(s : String) -> Bool {
  let trimmed = @spec.trim_spaces(s)
  if trimmed.is_empty() {
    return false
  }
  let chars = trimmed.to_array()
  let mut has_star = false
  for ch in chars {
    if ch == '*' {
      has_star = true
    }
  }
  has_star && chars[chars.length() - 1] == '\\'
}

///|
fn is_valid_iat_id_qualifier(s : String) -> Bool {
  s == "01" || s == "02" || s == "03"
}

///|
fn is_valid_ofac_indicator(s : String) -> Bool {
  s == " " || s == "0" || s == "1"
}

///|
fn validate_iat_header(
  ih : @record.IatBatchHeader,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let h_line = ih.line_num
  let fxi = ih.foreign_exchange_indicator
  let fxri = ih.foreign_exchange_ref_indicator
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
  } else if fxi == "FF" {
    if fxri != " " && fxri != "3" {
      issues.push(
        @record.ValidationIssue::error(
          "ACH045",
          h_line,
          23,
          "foreign_exchange_ref_indicator",
          "IAT ForeignExchangeRefIndicator must be ' ' or '3' when ForeignExchangeIndicator is 'FF', got '\{fxri}'",
        ),
      )
    }
  } else if fxri != "1" && fxri != "2" && fxri != "3" {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        h_line,
        23,
        "foreign_exchange_ref_indicator",
        "IAT ForeignExchangeRefIndicator must be '1', '2', or '3' for FV/VF, got '\{fxri}'",
      ),
    )
  }
  if !@spec.is_valid_iso3166_country(ih.iso_destination_country) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        h_line,
        39,
        "iso_destination_country",
        "IAT ISODestinationCountry '\{ih.iso_destination_country}' is not a valid ISO 3166-1 alpha-2 country code",
      ),
    )
  }
  if !@spec.is_valid_iso4217_currency(ih.iso_originating_currency) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        h_line,
        64,
        "iso_originating_currency",
        "IAT ISOOriginatingCurrency '\{ih.iso_originating_currency}' is not a valid ISO 4217 currency code",
      ),
    )
  }
  if !@spec.is_valid_iso4217_currency(ih.iso_destination_currency) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        h_line,
        67,
        "iso_destination_currency",
        "IAT ISODestinationCurrency '\{ih.iso_destination_currency}' is not a valid ISO 4217 currency code",
      ),
    )
  }
}

///|
fn validate_iat_entry(
  entry : @record.Entry,
  trace_tail7 : Int32?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let e_line = entry.detail.line_num()
  validate_iat_detail(entry, issues)
  // Index by addenda type code. Types 98 and 99 do not affect the 10–18 order.
  let counts = Array::make(19, 0)
  let mut last_stage = 0
  for add in entry.addenda {
    let stage = match add {
      @record.Addenda::A10(_) => 10
      @record.Addenda::A11(_) => 11
      @record.Addenda::A12(_) => 12
      @record.Addenda::A13(_) => 13
      @record.Addenda::A14(_) => 14
      @record.Addenda::A15(_) => 15
      @record.Addenda::A16(_) => 16
      @record.Addenda::A17(_) => 17
      @record.Addenda::A18(_) => 18
      @record.Addenda::A98(_) | @record.Addenda::A99(_) => 99
      _ => 0
    }
    if stage >= 10 && stage <= 18 && stage < last_stage {
      issues.push(
        @record.ValidationIssue::error(
          "ACH045",
          add.line_num(),
          2,
          "addenda_order",
          "IAT Addenda\{add.type_code()} appeared out of ascending order after Addenda\{last_stage}",
        ),
      )
    }
    if stage >= 10 && stage <= 18 {
      last_stage = stage
      counts[stage] += 1
    }
    match add {
      @record.Addenda::A10(a) => validate_iat_addenda10(a, trace_tail7, issues)
      @record.Addenda::A11(a) => validate_iat_addenda11(a, trace_tail7, issues)
      @record.Addenda::A12(a) => validate_iat_addenda12(a, trace_tail7, issues)
      @record.Addenda::A13(a) => validate_iat_addenda13(a, trace_tail7, issues)
      @record.Addenda::A14(a) => validate_iat_addenda14(a, trace_tail7, issues)
      @record.Addenda::A15(a) => validate_iat_addenda15(a, trace_tail7, issues)
      @record.Addenda::A16(a) => validate_iat_addenda16(a, trace_tail7, issues)
      @record.Addenda::A17(a) =>
        validate_iat_addenda17(a, counts[17], trace_tail7, issues)
      @record.Addenda::A18(a) =>
        validate_iat_addenda18(a, counts[18], trace_tail7, issues)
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
  validate_iat_counts(counts, e_line, issues)
}

///|
fn validate_iat_detail(
  entry : @record.Entry,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  let detail = entry.detail
  let e_line = detail.line_num()
  match detail {
    @record.EntryDetailKind::Iat(ie) => {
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
      if !is_valid_ofac_indicator(ie.ofac_screening_indicator) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH045",
            e_line,
            77,
            "ofac_screening_indicator",
            "IAT OFACScreeningIndicator must be ' ', '0', or '1', got '\{ie.ofac_screening_indicator}'",
          ),
        )
      }
      if !is_valid_ofac_indicator(ie.secondary_ofac_indicator) {
        issues.push(
          @record.ValidationIssue::error(
            "ACH045",
            e_line,
            78,
            "secondary_ofac_indicator",
            "IAT SecondaryOFACIndicator must be ' ', '0', or '1', got '\{ie.secondary_ofac_indicator}'",
          ),
        )
      }
    }
    _ => ()
  }
}

///|
fn validate_iat_counts(
  counts : Array[Int32],
  e_line : Int32,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  if counts[10] != 1 ||
    counts[11] != 1 ||
    counts[12] != 1 ||
    counts[13] != 1 ||
    counts[14] != 1 ||
    counts[15] != 1 ||
    counts[16] != 1 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045", e_line, 79, "addenda", "IAT entry requires exactly one each of mandatory Addenda records (10, 11, 12, 13, 14, 15, 16)",
      ),
    )
  }
  if counts[17] > 2 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045", e_line, 79, "addenda", "IAT entry permits at most 2 Addenda17 remittance records",
      ),
    )
  }
  if counts[18] > 5 {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045", e_line, 79, "addenda", "IAT entry permits at most 5 Addenda18 correspondent bank records",
      ),
    )
  }
}

///|
fn validate_iat_sequence(
  kind : Int32,
  line : Int32,
  actual : Int32,
  trace_tail7 : Int32?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  match trace_tail7 {
    Some(t) if actual != t =>
      issues.push(
        @record.ValidationIssue::error(
          "ACH045",
          line,
          88,
          "entry_detail_sequence",
          "IAT Addenda\{kind} EntryDetailSequence \{actual} does not match TraceNumber suffix \{t}",
        ),
      )
    _ => ()
  }
}

///|
fn validate_iat_addenda10(
  a : @record.Addenda10,
  trace_tail7 : Int32?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  if !@spec.is_valid_iat_tx_type(a.transaction_type_code) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        4,
        "transaction_type_code",
        "IAT Addenda10 TransactionTypeCode '\{a.transaction_type_code}' is invalid",
      ),
    )
  }
  if @spec.trim_spaces(a.receiving_name).is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        47,
        "receiving_name",
        "IAT Addenda10 ReceivingName must not be blank",
      ),
    )
  }
  validate_iat_sequence(
    10,
    a.line_num,
    a.entry_detail_sequence,
    trace_tail7,
    issues,
  )
}

///|
fn validate_iat_addenda11(
  a : @record.Addenda11,
  trace_tail7 : Int32?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  if @spec.trim_spaces(a.originator_name).is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        4,
        "originator_name",
        "IAT Addenda11 OriginatorName must not be blank",
      ),
    )
  }
  if @spec.trim_spaces(a.originator_street_address).is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        39,
        "originator_street_address",
        "IAT Addenda11 OriginatorStreetAddress must not be blank",
      ),
    )
  }
  validate_iat_sequence(
    11,
    a.line_num,
    a.entry_detail_sequence,
    trace_tail7,
    issues,
  )
}

///|
fn validate_iat_addenda12(
  a : @record.Addenda12,
  trace_tail7 : Int32?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  if !has_iat_delimiters(a.originator_city_state) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        4,
        "originator_city_state",
        "IAT Addenda12 OriginatorCityState must use '*' separator and trailing '\\' delimiter",
      ),
    )
  }
  if !has_iat_delimiters(a.originator_country_postal) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        39,
        "originator_country_postal",
        "IAT Addenda12 OriginatorCountryPostal must use '*' separator and trailing '\\' delimiter",
      ),
    )
  }
  validate_iat_sequence(
    12,
    a.line_num,
    a.entry_detail_sequence,
    trace_tail7,
    issues,
  )
}

///|
fn validate_iat_addenda13(
  a : @record.Addenda13,
  trace_tail7 : Int32?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  if @spec.trim_spaces(a.odfi_name).is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        4,
        "odfi_name",
        "IAT Addenda13 ODFIName must not be blank",
      ),
    )
  }
  if !is_valid_iat_id_qualifier(a.odfi_id_qualifier) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        39,
        "odfi_id_qualifier",
        "IAT Addenda13 ODFIIDQualifier must be '01', '02', or '03', got '\{a.odfi_id_qualifier}'",
      ),
    )
  }
  if @spec.trim_spaces(a.odfi_identification).is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        41,
        "odfi_identification",
        "IAT Addenda13 ODFIIdentification must not be blank",
      ),
    )
  }
  let bc = @spec.trim_spaces(a.odfi_branch_country)
  if !@spec.is_valid_iso3166_country(bc) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        75,
        "odfi_branch_country",
        "IAT Addenda13 ODFIBranchCountry '\{bc}' is not a valid ISO 3166-1 alpha-2 country code",
      ),
    )
  }
  validate_iat_sequence(
    13,
    a.line_num,
    a.entry_detail_sequence,
    trace_tail7,
    issues,
  )
}

///|
fn validate_iat_addenda14(
  a : @record.Addenda14,
  trace_tail7 : Int32?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  if @spec.trim_spaces(a.rdfi_name).is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        4,
        "rdfi_name",
        "IAT Addenda14 RDFIName must not be blank",
      ),
    )
  }
  if !is_valid_iat_id_qualifier(a.rdfi_id_qualifier) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        39,
        "rdfi_id_qualifier",
        "IAT Addenda14 RDFIIDQualifier must be '01', '02', or '03', got '\{a.rdfi_id_qualifier}'",
      ),
    )
  }
  if @spec.trim_spaces(a.rdfi_identification).is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        41,
        "rdfi_identification",
        "IAT Addenda14 RDFIIdentification must not be blank",
      ),
    )
  }
  let bc = @spec.trim_spaces(a.rdfi_branch_country)
  if !@spec.is_valid_iso3166_country(bc) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        75,
        "rdfi_branch_country",
        "IAT Addenda14 RDFIBranchCountry '\{bc}' is not a valid ISO 3166-1 alpha-2 country code",
      ),
    )
  }
  validate_iat_sequence(
    14,
    a.line_num,
    a.entry_detail_sequence,
    trace_tail7,
    issues,
  )
}

///|
fn validate_iat_addenda15(
  a : @record.Addenda15,
  trace_tail7 : Int32?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  if @spec.trim_spaces(a.receiver_street_address).is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        19,
        "receiver_street_address",
        "IAT Addenda15 ReceiverStreetAddress must not be blank",
      ),
    )
  }
  validate_iat_sequence(
    15,
    a.line_num,
    a.entry_detail_sequence,
    trace_tail7,
    issues,
  )
}

///|
fn validate_iat_addenda16(
  a : @record.Addenda16,
  trace_tail7 : Int32?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  if !has_iat_delimiters(a.receiver_city_state) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        4,
        "receiver_city_state",
        "IAT Addenda16 ReceiverCityState must use '*' separator and trailing '\\' delimiter",
      ),
    )
  }
  if !has_iat_delimiters(a.receiver_country_postal) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        39,
        "receiver_country_postal",
        "IAT Addenda16 ReceiverCountryPostal must use '*' separator and trailing '\\' delimiter",
      ),
    )
  }
  validate_iat_sequence(
    16,
    a.line_num,
    a.entry_detail_sequence,
    trace_tail7,
    issues,
  )
}

///|
fn validate_iat_addenda17(
  a : @record.Addenda17,
  ordinal : Int32,
  trace_tail7 : Int32?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  if a.sequence_number != ordinal {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        84,
        "sequence_number",
        "IAT Addenda17 SequenceNumber is \{a.sequence_number}, expected \{ordinal}",
      ),
    )
  }
  if @spec.trim_spaces(a.payment_related_info).is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        4,
        "payment_related_info",
        "IAT Addenda17 PaymentRelatedInfo must not be blank",
      ),
    )
  }
  validate_iat_sequence(
    17,
    a.line_num,
    a.entry_detail_sequence,
    trace_tail7,
    issues,
  )
}

///|
fn validate_iat_addenda18(
  a : @record.Addenda18,
  ordinal : Int32,
  trace_tail7 : Int32?,
  issues : Array[@record.ValidationIssue],
) -> Unit {
  if a.sequence_number != ordinal {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        84,
        "sequence_number",
        "IAT Addenda18 SequenceNumber is \{a.sequence_number}, expected \{ordinal}",
      ),
    )
  }
  if @spec.trim_spaces(a.foreign_correspondent_name).is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        4,
        "foreign_correspondent_name",
        "IAT Addenda18 ForeignCorrespondentName must not be blank",
      ),
    )
  }
  if !is_valid_iat_id_qualifier(a.id_qualifier) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        39,
        "id_qualifier",
        "IAT Addenda18 IDQualifier must be '01', '02', or '03', got '\{a.id_qualifier}'",
      ),
    )
  }
  if @spec.trim_spaces(a.id_number).is_empty() {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        41,
        "id_number",
        "IAT Addenda18 IDNumber must not be blank",
      ),
    )
  }
  let bc = @spec.trim_spaces(a.branch_country)
  if !@spec.is_valid_iso3166_country(bc) {
    issues.push(
      @record.ValidationIssue::error(
        "ACH045",
        a.line_num,
        75,
        "branch_country",
        "IAT Addenda18 BranchCountry '\{bc}' is not a valid ISO 3166-1 alpha-2 country code",
      ),
    )
  }
  validate_iat_sequence(
    18,
    a.line_num,
    a.entry_detail_sequence,
    trace_tail7,
    issues,
  )
}
