///|
fn record_lines(file : @record.AchFile) -> Array[String] {
  let lines : Array[String] = []
  lines.push(file.header.to_line())
  for batch in file.batches {
    lines.push(batch.header.to_line())
    for entry in batch.entries {
      lines.push(entry.detail.to_line())
      for addenda in entry.addenda {
        lines.push(addenda.to_line())
      }
    }
    lines.push(batch.control.to_line())
  }
  lines.push(file.control.to_line())
  let rem = lines.length() % @spec.blocking_factor
  let needed_padding = if rem == 0 { 0 } else { @spec.blocking_factor - rem }
  let pad = @spec.padding_line()
  for _ in 0..<needed_padding {
    lines.push(pad)
  }
  lines
}

///|
fn render_lines(lines : Array[String]) -> String {
  let buf = StringBuilder()
  for line in lines {
    buf.write_string(line)
    buf.write_char('\n')
  }
  buf.to_string()
}

///|
/// Encode a file that has already been validated. For untrusted data use
/// serialize_checked to reject unrepresentable amounts and malformed lines.
pub fn serialize(file : @record.AchFile) -> String {
  render_lines(record_lines(file))
}

///|
/// Check monetary field ranges, totals and each 94-byte output line before
/// emitting the file. This does not replace business rule validation.
pub fn serialize_checked(
  file : @record.AchFile,
) -> Result[String, @record.ParseError] {
  if file.check_amounts() is Some(err) {
    return Err(err)
  }
  let has_adv = file.batches.any(fn(b) { b.header.sec_code() == "ADV" })
  if (file.control is Adv(_)) != has_adv {
    return Err(
      @record.ParseError::new(
        file.control.line_num(),
        1,
        "File control layout does not match batches",
      ),
    )
  }
  // Reject transaction codes and routing fields which would otherwise be
  // changed by zero padding, sign removal or truncation during formatting.
  let mut line_num = 1
  for batch in file.batches {
    line_num += 1
    for entry in batch.entries {
      line_num += 1
      let d = entry.detail
      let code = d.transaction_code()
      if code < 0 || code > 99 {
        return Err(
          @record.ParseError::new(
            line_num, 2, "Transaction code must fit two digits",
          ),
        )
      }
      if d.rdfi_identification().length() != 8 || d.check_digit().length() != 1 {
        return Err(
          @record.ParseError::new(
            line_num, 4, "RDFI requires eight digits and one check digit",
          ),
        )
      }
      line_num += entry.addenda.length()
    }
    line_num += 1
  }
  let lines = record_lines(file)
  for i, line in lines {
    if line.length() != @spec.record_length || !@spec.is_ascii_printable(line) {
      return Err(
        @record.ParseError::new(
          i + 1,
          1,
          "Each output record must contain 94 printable ASCII bytes",
        ),
      )
    }
  }
  Ok(render_lines(lines))
}
