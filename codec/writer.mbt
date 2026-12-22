///|
/// Serialize an `@record.AchFile` into canonical 94-character NACHA lines padded to
/// a multiple of the 10-record blocking factor with `'9'` fill lines.
pub fn serialize(file : @record.AchFile) -> String {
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
  let buf = StringBuilder()
  for line in lines {
    buf.write_string(line)
    buf.write_char('\n')
  }
  buf.to_string()
}
