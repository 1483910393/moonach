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
/// Serialize a parsed `@record.AchFile` to formatted JSON for inspection and interoperability.
pub fn to_json(file : @record.AchFile) -> String {
  let buf = StringBuilder()
  buf.write_string("{\n")
  buf.write_string("  \"file_header\": {\n")
  buf.write_string(
    "    \"immediate_destination\": \{json_escape(@spec.trim_spaces(file.header.immediate_destination))},\n",
  )
  buf.write_string(
    "    \"immediate_origin\": \{json_escape(@spec.trim_spaces(file.header.immediate_origin))},\n",
  )
  buf.write_string(
    "    \"file_creation_date\": \{json_escape(file.header.file_creation_date)},\n",
  )
  buf.write_string(
    "    \"file_creation_time\": \{json_escape(@spec.trim_spaces(file.header.file_creation_time))},\n",
  )
  buf.write_string(
    "    \"file_id_modifier\": \{json_escape(file.header.file_id_modifier)},\n",
  )
  buf.write_string(
    "    \"immediate_destination_name\": \{json_escape(@spec.trim_right_spaces(file.header.immediate_destination_name))},\n",
  )
  buf.write_string(
    "    \"immediate_origin_name\": \{json_escape(@spec.trim_right_spaces(file.header.immediate_origin_name))}\n",
  )
  buf.write_string("  },\n")
  buf.write_string("  \"batches\": [\n")
  for bi, batch in file.batches {
    buf.write_string("    {\n")
    buf.write_string(
      "      \"batch_number\": \{batch.header.batch_number()},\n",
    )
    buf.write_string(
      "      \"service_class_code\": \{batch.header.service_class_code()},\n",
    )
    buf.write_string(
      "      \"sec_code\": \{json_escape(batch.header.sec_code())},\n",
    )
    buf.write_string(
      "      \"odfi_identification\": \{json_escape(batch.header.odfi_identification())},\n",
    )
    buf.write_string("      \"entries\": [\n")
    for ei, entry in batch.entries {
      buf.write_string("        {\n")
      buf.write_string(
        "          \"transaction_code\": \{entry.detail.transaction_code()},\n",
      )
      buf.write_string(
        "          \"rdfi_routing\": \{json_escape(entry.detail.rdfi_identification() + entry.detail.check_digit())},\n",
      )
      buf.write_string(
        "          \"amount_cents\": \{entry.detail.amount()},\n",
      )
      buf.write_string(
        "          \"trace_number\": \{json_escape(entry.detail.trace_number())},\n",
      )
      buf.write_string("          \"addenda\": [")
      for ai, add in entry.addenda {
        if ai > 0 {
          buf.write_string(", ")
        }
        buf.write_string(json_escape(add.type_code()))
      }
      buf.write_string("]\n")
      buf.write_string("        }")
      if ei + 1 < batch.entries.length() {
        buf.write_char(',')
      }
      buf.write_char('\n')
    }
    buf.write_string("      ],\n")
    buf.write_string(
      "      \"entry_addenda_count\": \{batch.control.entry_addenda_count()},\n",
    )
    buf.write_string("      \"entry_hash\": \{batch.control.entry_hash()},\n")
    buf.write_string("      \"total_debit\": \{batch.control.total_debit()},\n")
    buf.write_string(
      "      \"total_credit\": \{batch.control.total_credit()}\n",
    )
    buf.write_string("    }")
    if bi + 1 < file.batches.length() {
      buf.write_char(',')
    }
    buf.write_char('\n')
  }
  buf.write_string("  ],\n")
  buf.write_string("  \"file_control\": {\n")
  buf.write_string("    \"batch_count\": \{file.control.batch_count()},\n")
  buf.write_string("    \"block_count\": \{file.control.block_count()},\n")
  buf.write_string(
    "    \"entry_addenda_count\": \{file.control.entry_addenda_count()},\n",
  )
  buf.write_string("    \"entry_hash\": \{file.control.entry_hash()},\n")
  buf.write_string("    \"total_debit\": \{file.control.total_debit()},\n")
  buf.write_string("    \"total_credit\": \{file.control.total_credit()}\n")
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
