///|
/// Split raw NACHA ACH content into 94-character record lines, supporting LF, CRLF,
/// or contiguous unseparated 94*N character streams.
fn split_ach_lines(input : String) -> Result[Array[String], @record.ParseError] {
  if input.is_empty() {
    return Err(@record.ParseError::new(1, 1, "empty ACH input"))
  }
  // Count characters, not UTF-16 code units, so malformed streams retain
  // their original length diagnostics. Only buffer one record at a time.
  let lines : Array[String] = []
  let buf = StringBuilder(capacity=@spec.record_length)
  let mut count = 0
  for ch in input {
    if ch == '\r' || ch == '\n' {
      // A delimiter anywhere makes line boundaries authoritative.
      return split_delimited_ach_lines(input)
    }
    buf.write_char(ch)
    count += 1
    if count % @spec.record_length == 0 {
      lines.push(buf.to_string())
      buf.reset()
    }
  }
  if count % @spec.record_length != 0 {
    return Err(
      @record.ParseError::new(
        1,
        1,
        "unseparated ACH stream length (\{count}) is not a multiple of 94",
      ),
    )
  }
  Ok(lines)
}

///|
fn split_delimited_ach_lines(
  input : String,
) -> Result[Array[String], @record.ParseError] {
  let raw_lines : Array[String] = []
  let chars = input.to_array()
  let n = chars.length()
  let mut i = 0
  let buf = StringBuilder()
  while i < n {
    let ch = chars[i]
    if ch == '\r' {
      raw_lines.push(buf.to_string())
      buf.reset()
      if i + 1 < n && chars[i + 1] == '\n' {
        i += 2
      } else {
        i += 1
      }
    } else if ch == '\n' {
      raw_lines.push(buf.to_string())
      buf.reset()
      i += 1
    } else {
      buf.write_char(ch)
      i += 1
    }
  }
  let tail = buf.to_string()
  if !tail.is_empty() {
    raw_lines.push(tail)
  }
  // Reject completely blank lines inside file; ignore only final empty line already excluded above
  if raw_lines.is_empty() {
    return Err(@record.ParseError::new(1, 1, "empty ACH input"))
  }
  Ok(raw_lines)
}

///|
/// Parse a complete 94-byte fixed-width NACHA ACH file into an `@record.AchFile`.
pub fn parse(input : String) -> Result[@record.AchFile, @record.ParseError] {
  let lines = match split_ach_lines(input) {
    Err(e) => return Err(e)
    Ok(ls) => ls
  }
  for idx, line in lines {
    let line_num = idx + 1
    if line.length() != @spec.record_length {
      return Err(
        @record.ParseError::new(
          line_num,
          1,
          "record must be exactly 94 characters, got \{line.length()}",
        ),
      )
    }
    if !@spec.is_ascii_printable(line) {
      return Err(
        @record.ParseError::new(
          line_num, 1, "record contains non-printable ASCII character",
        ),
      )
    }
  }
  // Line 1: FileHeader (Record Type 1)
  let header = match @record.parse_file_header(lines[0], 1) {
    Err(e) => return Err(e)
    Ok(h) => h
  }
  let batches : Array[@record.Batch] = []
  let mut has_adv = false
  let mut cur_header : @record.BatchHeaderKind? = None
  let mut cur_entries : Array[@record.Entry] = []
  let mut file_control : @record.FileControlKind? = None
  let mut padding_lines = 0
  let pad_str = @spec.padding_line()

  for idx in 1..<lines.length() {
    let line = lines[idx]
    let line_num = idx + 1
    let rec_type = @spec.slice_field(line, 0, 1)

    match file_control {
      Some(_) =>
        if line == pad_str {
          padding_lines += 1
        } else {
          return Err(
            @record.ParseError::new(
              line_num, 1, "unexpected record after FileControl (expected 94-char '9' padding)",
            ),
          )
        }
      None =>
        match rec_type {
          "5" => {
            if cur_header is Some(_) {
              return Err(
                @record.ParseError::new(
                  line_num, 1, "unexpected BatchHeader '5' before closing previous batch with '8'",
                ),
              )
            }
            let sec = @spec.slice_field(line, 50, 53)
            let bh : @record.BatchHeaderKind = if sec == "IAT" {
              match @record.parse_iat_batch_header(line, line_num) {
                Err(e) => return Err(e)
                Ok(h) => @record.BatchHeaderKind::Iat(h)
              }
            } else {
              match @record.parse_batch_header(line, line_num) {
                Err(e) => return Err(e)
                Ok(h) => @record.BatchHeaderKind::Standard(h)
              }
            }
            if sec == "ADV" {
              has_adv = true
            }
            cur_header = Some(bh)
            cur_entries = []
          }
          "6" => {
            let bh = match cur_header {
              Some(h) => h
              None =>
                return Err(
                  @record.ParseError::new(
                    line_num, 1, "EntryDetail '6' found outside of any BatchHeader '5'",
                  ),
                )
            }
            let sec = bh.sec_code()
            let detail : @record.EntryDetailKind = if sec == "IAT" {
              match @record.parse_iat_entry_detail(line, line_num) {
                Err(e) => return Err(e)
                Ok(e) => @record.EntryDetailKind::Iat(e)
              }
            } else if sec == "ADV" {
              match @record.parse_adv_entry_detail(line, line_num) {
                Err(e) => return Err(e)
                Ok(e) => @record.EntryDetailKind::Adv(e)
              }
            } else {
              match @record.parse_entry_detail(line, line_num) {
                Err(e) => return Err(e)
                Ok(e) => @record.EntryDetailKind::Standard(e)
              }
            }
            cur_entries.push({ detail, addenda: [], })
          }
          "7" => {
            if cur_header is None || cur_entries.is_empty() {
              return Err(
                @record.ParseError::new(
                  line_num, 1, "Addenda '7' must immediately follow an EntryDetail '6'",
                ),
              )
            }
            let addenda = match @record.parse_addenda(line, line_num) {
              Err(e) => return Err(e)
              Ok(a) => a
            }
            let last_idx = cur_entries.length() - 1
            cur_entries[last_idx].addenda.push(addenda)
          }
          "8" => {
            let bh = match cur_header {
              Some(h) => h
              None =>
                return Err(
                  @record.ParseError::new(
                    line_num, 1, "BatchControl '8' without matching BatchHeader '5'",
                  ),
                )
            }
            let bc : @record.BatchControlKind = if bh.sec_code() == "ADV" {
              match @record.parse_adv_batch_control(line, line_num) {
                Err(e) => return Err(e)
                Ok(c) => @record.BatchControlKind::Adv(c)
              }
            } else {
              match @record.parse_batch_control(line, line_num) {
                Err(e) => return Err(e)
                Ok(c) => @record.BatchControlKind::Standard(c)
              }
            }
            batches.push({ header: bh, entries: cur_entries, control: bc, })
            cur_header = None
            cur_entries = []
          }
          "9" => {
            if cur_header is Some(_) {
              return Err(
                @record.ParseError::new(
                  line_num, 1, "FileControl '9' encountered before closing active batch with '8'",
                ),
              )
            }
            if line == pad_str {
              return Err(
                @record.ParseError::new(
                  line_num, 1, "blocking padding line encountered before FileControl '9'",
                ),
              )
            }
            let fc : @record.FileControlKind = if has_adv {
              match @record.parse_adv_file_control(line, line_num) {
                Err(e) => return Err(e)
                Ok(c) => @record.FileControlKind::Adv(c)
              }
            } else {
              match @record.parse_file_control(line, line_num) {
                Err(e) => return Err(e)
                Ok(c) => @record.FileControlKind::Standard(c)
              }
            }
            file_control = Some(fc)
          }
          "1" =>
            return Err(
              @record.ParseError::new(
                line_num, 1, "duplicate FileHeader '1' inside single ACH file",
              ),
            )
          _ =>
            return Err(
              @record.ParseError::new(
                line_num,
                1,
                "unknown NACHA record type '\{rec_type}'",
              ),
            )
        }
    }
  }

  if cur_header is Some(_) {
    return Err(
      @record.ParseError::new(
        lines.length(),
        1,
        "unterminated batch: missing BatchControl '8' and FileControl '9'",
      ),
    )
  }
  let control = match file_control {
    Some(fc) => fc
    None =>
      return Err(
        @record.ParseError::new(
          lines.length(),
          1,
          "missing FileControl record '9'",
        ),
      )
  }
  Ok({ header, batches, control, padding_lines, total_lines: lines.length(), })
}
