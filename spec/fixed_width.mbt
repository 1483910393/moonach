///|
/// Fixed record width defined by the 2024 NACHA Operating Rules (94 ASCII characters).
pub let record_length : Int32 = 94

///|
/// Blocking factor defined by NACHA (files are padded with '9' lines to multiples of 10 records).
pub let blocking_factor : Int32 = 10

///|
/// 1-based line and column coordinate inside a NACHA ACH file.
#derive(Debug, Eq)
pub struct Pos {
  line : Int32
  col : Int32
}

///|
pub fn Pos::new(line : Int32, col : Int32) -> Pos {
  { line, col, }
}

///|
pub fn Pos::to_string(self : Pos) -> String {
  "line \{self.line}, col \{self.col}"
}

///|
/// Repeat a single character `count` times (empty if `count <= 0`).
pub fn repeat_char(ch : Char, count : Int32) -> String {
  if count <= 0 {
    return ""
  }
  let buf = StringBuilder()
  for _ in 0..<count {
    buf.write_char(ch)
  }
  buf.to_string()
}

///|
/// Extract a 0-based half-open character slice `[start, end)` safely.
pub fn slice_field(line : String, start : Int32, end : Int32) -> String {
  let chars = line.to_array()
  let n = chars.length()
  let lo = if start < 0 { 0 } else if start > n { n } else { start }
  let hi = if end < lo { lo } else if end > n { n } else { end }
  let buf = StringBuilder()
  for i in lo..<hi {
    buf.write_char(chars[i])
  }
  buf.to_string()
}

///|
/// Format an alphanumeric NACHA field: left-aligned, space-padded on right, truncated to `width`.
pub fn pad_right(s : String, width : Int32) -> String {
  if width <= 0 {
    return ""
  }
  let chars = s.to_array()
  let buf = StringBuilder()
  let take = if chars.length() < width { chars.length() } else { width }
  for i in 0..<take {
    buf.write_char(chars[i])
  }
  for _ in take..<width {
    buf.write_char(' ')
  }
  buf.to_string()
}

///|
/// Format a right-aligned space-padded field (e.g., 10-char Immediate Destination/Origin).
pub fn pad_left_space(s : String, width : Int32) -> String {
  if width <= 0 {
    return ""
  }
  let chars = s.to_array()
  let len = chars.length()
  let buf = StringBuilder()
  if len >= width {
    let start = len - width
    for i in start..<len {
      buf.write_char(chars[i])
    }
  } else {
    for _ in 0..<(width - len) {
      buf.write_char(' ')
    }
    for ch in chars {
      buf.write_char(ch)
    }
  }
  buf.to_string()
}

///|
/// Format a numeric NACHA field: right-aligned, zero-padded on left; keeps rightmost `width` chars if longer.
pub fn pad_left_zero(s : String, width : Int32) -> String {
  if width <= 0 {
    return ""
  }
  let chars = s.to_array()
  let len = chars.length()
  let buf = StringBuilder()
  if len >= width {
    let start = len - width
    for i in start..<len {
      buf.write_char(chars[i])
    }
  } else {
    for _ in 0..<(width - len) {
      buf.write_char('0')
    }
    for ch in chars {
      buf.write_char(ch)
    }
  }
  buf.to_string()
}

///|
/// Format a non-negative `Int64` as zero-padded ASCII digits of exact `width`.
pub fn format_int64_zero(v : Int64, width : Int32) -> String {
  let abs_v = if v < 0L { -v } else { v }
  pad_left_zero(abs_v.to_string(), width)
}

///|
/// Format a non-negative `Int32` as zero-padded ASCII digits of exact `width`.
pub fn format_int32_zero(v : Int32, width : Int32) -> String {
  let abs_v = if v < 0 { -v } else { v }
  pad_left_zero(abs_v.to_string(), width)
}

///|
/// Parse an ASCII decimal digit string into a non-negative `Int64`.
/// Rejects empty strings, signs, whitespace, non-digits, and values above Int64.MAX.
pub fn parse_uint64_digits(s : String) -> Int64? {
  let chars = s.to_array()
  if chars.is_empty() {
    return None
  }
  let mut acc = 0L
  for ch in chars {
    if ch < '0' || ch > '9' {
      return None
    }
    let digit = (ch.to_int() - '0'.to_int()).to_int64()
    // A 20-column ADV total can exceed the signed 64-bit range.
    if acc > 922_337_203_685_477_580L ||
      (acc == 922_337_203_685_477_580L && digit > 7L) {
      return None
    }
    acc = acc * 10L + digit
  }
  Some(acc)
}

///|
/// Parse an ASCII decimal digit string into a non-negative `Int32`.
pub fn parse_int32_digits(s : String) -> Int32? {
  match parse_uint64_digits(s) {
    Some(v) if v <= 2_147_483_647L => Some(v.to_int())
    _ => None
  }
}

///|
/// Check whether every character in `s` is printable 7-bit ASCII (`0x20`..=`0x7E`).
pub fn is_ascii_printable(s : String) -> Bool {
  for ch in s {
    let code = ch.to_int()
    if code < 0x20 || code > 0x7E {
      return false
    }
  }
  true
}

///|
/// Check whether `s` is non-empty and consists solely of ASCII digits `'0'..'9'`.
pub fn is_all_digits(s : String) -> Bool {
  let chars = s.to_array()
  if chars.is_empty() {
    return false
  }
  for ch in chars {
    if ch < '0' || ch > '9' {
      return false
    }
  }
  true
}

///|
/// Trim trailing ASCII spaces from a fixed-width alphanumeric field.
pub fn trim_right_spaces(s : String) -> String {
  let chars = s.to_array()
  let mut end = chars.length()
  while end > 0 && chars[end - 1] == ' ' {
    end -= 1
  }
  let buf = StringBuilder()
  for i in 0..<end {
    buf.write_char(chars[i])
  }
  buf.to_string()
}

///|
/// Trim leading and trailing ASCII spaces.
pub fn trim_spaces(s : String) -> String {
  let chars = s.to_array()
  let mut start = 0
  let mut end = chars.length()
  while start < end && chars[start] == ' ' {
    start += 1
  }
  while end > start && chars[end - 1] == ' ' {
    end -= 1
  }
  let buf = StringBuilder()
  for i in start..<end {
    buf.write_char(chars[i])
  }
  buf.to_string()
}

///|
/// Return the canonical 94-character `'9'` blocking padding line.
pub fn padding_line() -> String {
  repeat_char('9', record_length)
}
