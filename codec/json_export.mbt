///|
fn json_escape(s : String) -> String {
  let buf = StringBuilder()
  buf.write_char('"')
  for ch in s {
    match ch {
      '"' => buf.write_string("\\\"")
      '\\' => buf.write_string("\\\\")
      '\n' => buf.write_string("\\n")
      '\r' => buf.write_string("\\r")
      '\t' => buf.write_string("\\t")
      _ => buf.write_char(ch)
    }
  }
  buf.write_char('"')
  buf.to_string()
}

///|
fn write_addenda_json(buf : StringBuilder, add : @record.Addenda) -> Unit {
  buf.write_string("{\"type_code\": \{json_escape(add.type_code())}")
  match add {
    @record.Addenda::A02(a) => {
      buf.write_string(
        ", \"reference_info_1\": \{json_escape(a.reference_info_1)}",
      )
      buf.write_string(
        ", \"reference_info_2\": \{json_escape(a.reference_info_2)}",
      )
      buf.write_string(
        ", \"terminal_id_code\": \{json_escape(a.terminal_id_code)}",
      )
      buf.write_string(
        ", \"transaction_serial\": \{json_escape(a.transaction_serial)}",
      )
      buf.write_string(
        ", \"transaction_date\": \{json_escape(a.transaction_date)}",
      )
      buf.write_string(
        ", \"auth_code_or_exp\": \{json_escape(a.auth_code_or_exp)}",
      )
      buf.write_string(
        ", \"terminal_location\": \{json_escape(a.terminal_location)}",
      )
      buf.write_string(", \"terminal_city\": \{json_escape(a.terminal_city)}")
      buf.write_string(", \"terminal_state\": \{json_escape(a.terminal_state)}")
      buf.write_string(", \"trace_number\": \{json_escape(a.trace_number)}")
    }
    @record.Addenda::A05(a) => {
      buf.write_string(
        ", \"payment_related_info\": \{json_escape(a.payment_related_info)}",
      )
      buf.write_string(", \"sequence_number\": \{a.sequence_number}")
      buf.write_string(
        ", \"entry_detail_sequence\": \{a.entry_detail_sequence}",
      )
    }
    @record.Addenda::A10(a) => {
      buf.write_string(
        ", \"transaction_type_code\": \{json_escape(a.transaction_type_code)}",
      )
      buf.write_string(
        ", \"foreign_payment_amount\": \{a.foreign_payment_amount}",
      )
      buf.write_string(
        ", \"foreign_trace_number\": \{json_escape(a.foreign_trace_number)}",
      )
      buf.write_string(", \"receiving_name\": \{json_escape(a.receiving_name)}")
      buf.write_string(", \"reserved\": \{json_escape(a.reserved)}")
      buf.write_string(
        ", \"entry_detail_sequence\": \{a.entry_detail_sequence}",
      )
    }
    @record.Addenda::A11(a) => {
      buf.write_string(
        ", \"originator_name\": \{json_escape(a.originator_name)}",
      )
      buf.write_string(
        ", \"originator_street_address\": \{json_escape(a.originator_street_address)}",
      )
      buf.write_string(", \"reserved\": \{json_escape(a.reserved)}")
      buf.write_string(
        ", \"entry_detail_sequence\": \{a.entry_detail_sequence}",
      )
    }
    @record.Addenda::A12(a) => {
      buf.write_string(
        ", \"originator_city_state\": \{json_escape(a.originator_city_state)}",
      )
      buf.write_string(
        ", \"originator_country_postal\": \{json_escape(a.originator_country_postal)}",
      )
      buf.write_string(", \"reserved\": \{json_escape(a.reserved)}")
      buf.write_string(
        ", \"entry_detail_sequence\": \{a.entry_detail_sequence}",
      )
    }
    @record.Addenda::A13(a) => {
      buf.write_string(", \"odfi_name\": \{json_escape(a.odfi_name)}")
      buf.write_string(
        ", \"odfi_id_qualifier\": \{json_escape(a.odfi_id_qualifier)}",
      )
      buf.write_string(
        ", \"odfi_identification\": \{json_escape(a.odfi_identification)}",
      )
      buf.write_string(
        ", \"odfi_branch_country\": \{json_escape(a.odfi_branch_country)}",
      )
      buf.write_string(", \"reserved\": \{json_escape(a.reserved)}")
      buf.write_string(
        ", \"entry_detail_sequence\": \{a.entry_detail_sequence}",
      )
    }
    @record.Addenda::A14(a) => {
      buf.write_string(", \"rdfi_name\": \{json_escape(a.rdfi_name)}")
      buf.write_string(
        ", \"rdfi_id_qualifier\": \{json_escape(a.rdfi_id_qualifier)}",
      )
      buf.write_string(
        ", \"rdfi_identification\": \{json_escape(a.rdfi_identification)}",
      )
      buf.write_string(
        ", \"rdfi_branch_country\": \{json_escape(a.rdfi_branch_country)}",
      )
      buf.write_string(", \"reserved\": \{json_escape(a.reserved)}")
      buf.write_string(
        ", \"entry_detail_sequence\": \{a.entry_detail_sequence}",
      )
    }
    @record.Addenda::A15(a) => {
      buf.write_string(
        ", \"receiver_id_number\": \{json_escape(a.receiver_id_number)}",
      )
      buf.write_string(
        ", \"receiver_street_address\": \{json_escape(a.receiver_street_address)}",
      )
      buf.write_string(", \"reserved\": \{json_escape(a.reserved)}")
      buf.write_string(
        ", \"entry_detail_sequence\": \{a.entry_detail_sequence}",
      )
    }
    @record.Addenda::A16(a) => {
      buf.write_string(
        ", \"receiver_city_state\": \{json_escape(a.receiver_city_state)}",
      )
      buf.write_string(
        ", \"receiver_country_postal\": \{json_escape(a.receiver_country_postal)}",
      )
      buf.write_string(", \"reserved\": \{json_escape(a.reserved)}")
      buf.write_string(
        ", \"entry_detail_sequence\": \{a.entry_detail_sequence}",
      )
    }
    @record.Addenda::A17(a) => {
      buf.write_string(
        ", \"payment_related_info\": \{json_escape(a.payment_related_info)}",
      )
      buf.write_string(", \"sequence_number\": \{a.sequence_number}")
      buf.write_string(
        ", \"entry_detail_sequence\": \{a.entry_detail_sequence}",
      )
    }
    @record.Addenda::A18(a) => {
      buf.write_string(
        ", \"foreign_correspondent_name\": \{json_escape(a.foreign_correspondent_name)}",
      )
      buf.write_string(", \"id_qualifier\": \{json_escape(a.id_qualifier)}")
      buf.write_string(", \"id_number\": \{json_escape(a.id_number)}")
      buf.write_string(", \"branch_country\": \{json_escape(a.branch_country)}")
      buf.write_string(", \"reserved\": \{json_escape(a.reserved)}")
      buf.write_string(", \"sequence_number\": \{a.sequence_number}")
      buf.write_string(
        ", \"entry_detail_sequence\": \{a.entry_detail_sequence}",
      )
    }
    @record.Addenda::A98(a) => {
      buf.write_string(", \"change_code\": \{json_escape(a.change_code)}")
      buf.write_string(", \"original_trace\": \{json_escape(a.original_trace)}")
      buf.write_string(", \"reserved1\": \{json_escape(a.reserved1)}")
      buf.write_string(", \"original_dfi\": \{json_escape(a.original_dfi)}")
      buf.write_string(", \"corrected_data\": \{json_escape(a.corrected_data)}")
      buf.write_string(", \"reserved2\": \{json_escape(a.reserved2)}")
      buf.write_string(", \"trace_number\": \{json_escape(a.trace_number)}")
    }
    @record.Addenda::A99(a) => {
      buf.write_string(", \"return_code\": \{json_escape(a.return_code)}")
      buf.write_string(", \"original_trace\": \{json_escape(a.original_trace)}")
      buf.write_string(", \"date_of_death\": \{json_escape(a.date_of_death)}")
      buf.write_string(", \"original_dfi\": \{json_escape(a.original_dfi)}")
      buf.write_string(
        ", \"addenda_information\": \{json_escape(a.addenda_information)}",
      )
      buf.write_string(", \"trace_number\": \{json_escape(a.trace_number)}")
    }
  }
  buf.write_char('}')
}

///|
/// Serialize a parsed `@record.AchFile` to lossless JSON supporting exact `from_json` round-trip.
pub fn to_json(file : @record.AchFile) -> String {
  let buf = StringBuilder()
  buf.write_string("{\n")
  buf.write_string("  \"file_header\": {\n")
  buf.write_string(
    "    \"priority_code\": \{json_escape(file.header.priority_code)},\n",
  )
  buf.write_string(
    "    \"immediate_destination\": \{json_escape(file.header.immediate_destination)},\n",
  )
  buf.write_string(
    "    \"immediate_origin\": \{json_escape(file.header.immediate_origin)},\n",
  )
  buf.write_string(
    "    \"file_creation_date\": \{json_escape(file.header.file_creation_date)},\n",
  )
  buf.write_string(
    "    \"file_creation_time\": \{json_escape(file.header.file_creation_time)},\n",
  )
  buf.write_string(
    "    \"file_id_modifier\": \{json_escape(file.header.file_id_modifier)},\n",
  )
  buf.write_string(
    "    \"record_size\": \{json_escape(file.header.record_size)},\n",
  )
  buf.write_string(
    "    \"blocking_factor\": \{json_escape(file.header.blocking_factor)},\n",
  )
  buf.write_string(
    "    \"format_code\": \{json_escape(file.header.format_code)},\n",
  )
  buf.write_string(
    "    \"immediate_destination_name\": \{json_escape(file.header.immediate_destination_name)},\n",
  )
  buf.write_string(
    "    \"immediate_origin_name\": \{json_escape(file.header.immediate_origin_name)},\n",
  )
  buf.write_string(
    "    \"reference_code\": \{json_escape(file.header.reference_code)}\n",
  )
  buf.write_string("  },\n")
  buf.write_string("  \"batches\": [\n")
  for bi, batch in file.batches {
    buf.write_string("    {\n")
    match batch.header {
      @record.BatchHeaderKind::Standard(bh) => {
        buf.write_string("      \"kind\": \"standard\",\n")
        buf.write_string(
          "      \"service_class_code\": \{bh.service_class_code},\n",
        )
        buf.write_string(
          "      \"company_name\": \{json_escape(bh.company_name)},\n",
        )
        buf.write_string(
          "      \"company_discretionary_data\": \{json_escape(bh.company_discretionary_data)},\n",
        )
        buf.write_string(
          "      \"company_identification\": \{json_escape(bh.company_identification)},\n",
        )
        buf.write_string("      \"sec_code\": \{json_escape(bh.sec_code)},\n")
        buf.write_string(
          "      \"company_entry_description\": \{json_escape(bh.company_entry_description)},\n",
        )
        buf.write_string(
          "      \"company_descriptive_date\": \{json_escape(bh.company_descriptive_date)},\n",
        )
        buf.write_string(
          "      \"effective_entry_date\": \{json_escape(bh.effective_entry_date)},\n",
        )
        buf.write_string(
          "      \"settlement_date\": \{json_escape(bh.settlement_date)},\n",
        )
        buf.write_string(
          "      \"originator_status_code\": \{json_escape(bh.originator_status_code)},\n",
        )
        buf.write_string(
          "      \"odfi_identification\": \{json_escape(bh.odfi_identification)},\n",
        )
        buf.write_string("      \"batch_number\": \{bh.batch_number},\n")
      }
      @record.BatchHeaderKind::Iat(ih) => {
        buf.write_string("      \"kind\": \"iat\",\n")
        buf.write_string(
          "      \"service_class_code\": \{ih.service_class_code},\n",
        )
        buf.write_string(
          "      \"iat_indicator\": \{json_escape(ih.iat_indicator)},\n",
        )
        buf.write_string(
          "      \"foreign_exchange_indicator\": \{json_escape(ih.foreign_exchange_indicator)},\n",
        )
        buf.write_string(
          "      \"foreign_exchange_ref_indicator\": \{json_escape(ih.foreign_exchange_ref_indicator)},\n",
        )
        buf.write_string(
          "      \"foreign_exchange_reference\": \{json_escape(ih.foreign_exchange_reference)},\n",
        )
        buf.write_string(
          "      \"iso_destination_country\": \{json_escape(ih.iso_destination_country)},\n",
        )
        buf.write_string(
          "      \"originator_identification\": \{json_escape(ih.originator_identification)},\n",
        )
        buf.write_string("      \"sec_code\": \{json_escape(ih.sec_code)},\n")
        buf.write_string(
          "      \"company_entry_description\": \{json_escape(ih.company_entry_description)},\n",
        )
        buf.write_string(
          "      \"iso_originating_currency\": \{json_escape(ih.iso_originating_currency)},\n",
        )
        buf.write_string(
          "      \"iso_destination_currency\": \{json_escape(ih.iso_destination_currency)},\n",
        )
        buf.write_string(
          "      \"effective_entry_date\": \{json_escape(ih.effective_entry_date)},\n",
        )
        buf.write_string(
          "      \"settlement_date\": \{json_escape(ih.settlement_date)},\n",
        )
        buf.write_string(
          "      \"originator_status_code\": \{json_escape(ih.originator_status_code)},\n",
        )
        buf.write_string(
          "      \"odfi_identification\": \{json_escape(ih.odfi_identification)},\n",
        )
        buf.write_string("      \"batch_number\": \{ih.batch_number},\n")
      }
    }
    buf.write_string("      \"entries\": [\n")
    for ei, entry in batch.entries {
      buf.write_string("        {\n")
      match entry.detail {
        @record.EntryDetailKind::Standard(ed) => {
          buf.write_string("          \"kind\": \"standard\",\n")
          buf.write_string(
            "          \"transaction_code\": \{ed.transaction_code},\n",
          )
          buf.write_string(
            "          \"rdfi_identification\": \{json_escape(ed.rdfi_identification)},\n",
          )
          buf.write_string(
            "          \"check_digit\": \{json_escape(ed.check_digit)},\n",
          )
          buf.write_string(
            "          \"dfi_account_number\": \{json_escape(ed.dfi_account_number)},\n",
          )
          buf.write_string("          \"amount\": \{ed.amount},\n")
          buf.write_string(
            "          \"identification_number\": \{json_escape(ed.identification_number)},\n",
          )
          buf.write_string(
            "          \"individual_name\": \{json_escape(ed.individual_name)},\n",
          )
          buf.write_string(
            "          \"discretionary_data\": \{json_escape(ed.discretionary_data)},\n",
          )
          buf.write_string(
            "          \"addenda_indicator\": \{ed.addenda_indicator},\n",
          )
          buf.write_string(
            "          \"trace_number\": \{json_escape(ed.trace_number)},\n",
          )
        }
        @record.EntryDetailKind::Iat(ie) => {
          buf.write_string("          \"kind\": \"iat\",\n")
          buf.write_string(
            "          \"transaction_code\": \{ie.transaction_code},\n",
          )
          buf.write_string(
            "          \"rdfi_identification\": \{json_escape(ie.rdfi_identification)},\n",
          )
          buf.write_string(
            "          \"check_digit\": \{json_escape(ie.check_digit)},\n",
          )
          buf.write_string(
            "          \"addenda_records_count\": \{ie.addenda_records_count},\n",
          )
          buf.write_string(
            "          \"reserved1\": \{json_escape(ie.reserved1)},\n",
          )
          buf.write_string("          \"amount\": \{ie.amount},\n")
          buf.write_string(
            "          \"dfi_account_number\": \{json_escape(ie.dfi_account_number)},\n",
          )
          buf.write_string(
            "          \"reserved2\": \{json_escape(ie.reserved2)},\n",
          )
          buf.write_string(
            "          \"ofac_screening_indicator\": \{json_escape(ie.ofac_screening_indicator)},\n",
          )
          buf.write_string(
            "          \"secondary_ofac_indicator\": \{json_escape(ie.secondary_ofac_indicator)},\n",
          )
          buf.write_string(
            "          \"addenda_indicator\": \{ie.addenda_indicator},\n",
          )
          buf.write_string(
            "          \"trace_number\": \{json_escape(ie.trace_number)},\n",
          )
        }
        @record.EntryDetailKind::Adv(ae) => {
          buf.write_string("          \"kind\": \"adv\",\n")
          buf.write_string(
            "          \"transaction_code\": \{ae.transaction_code},\n",
          )
          buf.write_string(
            "          \"rdfi_identification\": \{json_escape(ae.rdfi_identification)},\n",
          )
          buf.write_string(
            "          \"check_digit\": \{json_escape(ae.check_digit)},\n",
          )
          buf.write_string(
            "          \"dfi_account_number\": \{json_escape(ae.dfi_account_number)},\n",
          )
          buf.write_string("          \"amount\": \{ae.amount},\n")
          buf.write_string(
            "          \"advice_routing_number\": \{json_escape(ae.advice_routing_number)},\n",
          )
          buf.write_string(
            "          \"file_identification\": \{json_escape(ae.file_identification)},\n",
          )
          buf.write_string(
            "          \"ach_operator_data\": \{json_escape(ae.ach_operator_data)},\n",
          )
          buf.write_string(
            "          \"individual_name\": \{json_escape(ae.individual_name)},\n",
          )
          buf.write_string(
            "          \"discretionary_data\": \{json_escape(ae.discretionary_data)},\n",
          )
          buf.write_string(
            "          \"addenda_indicator\": \{ae.addenda_indicator},\n",
          )
          buf.write_string(
            "          \"ach_operator_routing\": \{json_escape(ae.ach_operator_routing)},\n",
          )
          buf.write_string(
            "          \"julian_day\": \{json_escape(ae.julian_day)},\n",
          )
          buf.write_string(
            "          \"sequence_number\": \{json_escape(ae.sequence_number)},\n",
          )
        }
      }
      buf.write_string("          \"addenda\": [")
      for ai, add in entry.addenda {
        if ai > 0 {
          buf.write_string(", ")
        }
        write_addenda_json(buf, add)
      }
      buf.write_string("]\n")
      buf.write_string("        }")
      if ei + 1 < batch.entries.length() {
        buf.write_char(',')
      }
      buf.write_char('\n')
    }
    buf.write_string("      ],\n")
    buf.write_string("      \"control\": {\n")
    match batch.control {
      @record.BatchControlKind::Standard(bc) => {
        buf.write_string("        \"kind\": \"standard\",\n")
        buf.write_string(
          "        \"service_class_code\": \{bc.service_class_code},\n",
        )
        buf.write_string(
          "        \"entry_addenda_count\": \{bc.entry_addenda_count},\n",
        )
        buf.write_string("        \"entry_hash\": \{bc.entry_hash},\n")
        buf.write_string("        \"total_debit\": \{bc.total_debit},\n")
        buf.write_string("        \"total_credit\": \{bc.total_credit},\n")
        buf.write_string(
          "        \"company_identification\": \{json_escape(bc.company_identification)},\n",
        )
        buf.write_string(
          "        \"message_auth_code\": \{json_escape(bc.message_auth_code)},\n",
        )
        buf.write_string("        \"reserved\": \{json_escape(bc.reserved)},\n")
        buf.write_string(
          "        \"odfi_identification\": \{json_escape(bc.odfi_identification)},\n",
        )
        buf.write_string("        \"batch_number\": \{bc.batch_number}\n")
      }
      @record.BatchControlKind::Adv(ac) => {
        buf.write_string("        \"kind\": \"adv\",\n")
        buf.write_string(
          "        \"service_class_code\": \{ac.service_class_code},\n",
        )
        buf.write_string(
          "        \"entry_addenda_count\": \{ac.entry_addenda_count},\n",
        )
        buf.write_string("        \"entry_hash\": \{ac.entry_hash},\n")
        buf.write_string("        \"total_debit\": \{ac.total_debit},\n")
        buf.write_string("        \"total_credit\": \{ac.total_credit},\n")
        buf.write_string(
          "        \"ach_operator_data\": \{json_escape(ac.ach_operator_data)},\n",
        )
        buf.write_string(
          "        \"odfi_identification\": \{json_escape(ac.odfi_identification)},\n",
        )
        buf.write_string("        \"batch_number\": \{ac.batch_number}\n")
      }
    }
    buf.write_string("      }\n")
    buf.write_string("    }")
    if bi + 1 < file.batches.length() {
      buf.write_char(',')
    }
    buf.write_char('\n')
  }
  buf.write_string("  ],\n")
  buf.write_string("  \"file_control\": {\n")
  match file.control {
    @record.FileControlKind::Standard(fc) => {
      buf.write_string("    \"kind\": \"standard\",\n")
      buf.write_string("    \"batch_count\": \{fc.batch_count},\n")
      buf.write_string("    \"block_count\": \{fc.block_count},\n")
      buf.write_string(
        "    \"entry_addenda_count\": \{fc.entry_addenda_count},\n",
      )
      buf.write_string("    \"entry_hash\": \{fc.entry_hash},\n")
      buf.write_string("    \"total_debit\": \{fc.total_debit},\n")
      buf.write_string("    \"total_credit\": \{fc.total_credit},\n")
      buf.write_string("    \"reserved\": \{json_escape(fc.reserved)}\n")
    }
    @record.FileControlKind::Adv(ac) => {
      buf.write_string("    \"kind\": \"adv\",\n")
      buf.write_string("    \"batch_count\": \{ac.batch_count},\n")
      buf.write_string("    \"block_count\": \{ac.block_count},\n")
      buf.write_string(
        "    \"entry_addenda_count\": \{ac.entry_addenda_count},\n",
      )
      buf.write_string("    \"entry_hash\": \{ac.entry_hash},\n")
      buf.write_string("    \"total_debit\": \{ac.total_debit},\n")
      buf.write_string("    \"total_credit\": \{ac.total_credit},\n")
      buf.write_string("    \"reserved\": \{json_escape(ac.reserved)}\n")
    }
  }
  buf.write_string("  }\n")
  buf.write_string("}")
  buf.to_string()
}

///|
/// Render a compact audit summary JSON combining file totals, SEC breakdown, and validation issues.
pub fn summary_json(
  file : @record.AchFile,
  issues : Array[@record.ValidationIssue],
) -> String {
  let mut error_count = 0
  let mut warn_count = 0
  for iss in issues {
    match iss.severity {
      @record.Severity::Error => error_count += 1
      @record.Severity::Warning => warn_count += 1
    }
  }
  let sec_codes : Array[String] = []
  let mut total_entries = 0
  let mut total_addenda = 0
  for b in file.batches {
    sec_codes.push(b.header.sec_code())
    total_entries += b.entries.length()
    for e in b.entries {
      total_addenda += e.addenda.length()
    }
  }
  let buf = StringBuilder()
  buf.write_string("{\n")
  buf.write_string("  \"valid\": \{error_count == 0},\n")
  buf.write_string("  \"error_count\": \{error_count},\n")
  buf.write_string("  \"warning_count\": \{warn_count},\n")
  buf.write_string("  \"batch_count\": \{file.batches.length()},\n")
  buf.write_string("  \"entry_count\": \{total_entries},\n")
  buf.write_string("  \"addenda_count\": \{total_addenda},\n")
  buf.write_string("  \"block_count\": \{file.control.block_count()},\n")
  buf.write_string("  \"entry_hash\": \{file.control.entry_hash()},\n")
  buf.write_string("  \"total_debit_cents\": \{file.control.total_debit()},\n")
  buf.write_string(
    "  \"total_credit_cents\": \{file.control.total_credit()},\n",
  )
  buf.write_string("  \"sec_codes\": [")
  for i, sc in sec_codes {
    if i > 0 {
      buf.write_string(", ")
    }
    buf.write_string(json_escape(sc))
  }
  buf.write_string("],\n")
  buf.write_string("  \"issues\": [")
  if !issues.is_empty() {
    buf.write_char('\n')
    for i, iss in issues {
      let sev = match iss.severity {
        @record.Severity::Error => "error"
        @record.Severity::Warning => "warning"
      }
      buf.write_string(
        "    {\"code\": \{json_escape(iss.code)}, \"severity\": \{json_escape(sev)}, \"line\": \{iss.pos.line}, \"field\": \{json_escape(iss.field)}, \"message\": \{json_escape(iss.message)}}",
      )
      if i + 1 < issues.length() {
        buf.write_char(',')
      }
      buf.write_char('\n')
    }
    buf.write_string("  ")
  }
  buf.write_string("]\n")
  buf.write_string("}")
  buf.to_string()
}
