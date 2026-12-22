///|
/// Compute the 9th ABA Routing Transit Number check digit (ANSI X9.100-160)
/// for an 8-digit routing prefix using weights 3, 7, 1, 3, 7, 1, 3, 7.
pub fn aba_check_digit(routing8 : String) -> Result[Char, String] {
  let chars = routing8.to_array()
  if chars.length() != 8 {
    return Err("routing prefix must be exactly 8 ASCII digits")
  }
  let weights = [3, 7, 1, 3, 7, 1, 3, 7]
  let mut sum = 0
  for i in 0..<8 {
    let ch = chars[i]
    if ch < '0' || ch > '9' {
      return Err("routing prefix must contain only ASCII digits")
    }
    let digit = ch.to_int() - '0'.to_int()
    sum += digit * weights[i]
  }
  let check = (10 - sum % 10) % 10
  let digits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']
  Ok(digits[check])
}

///|
/// Validate a 9-digit ABA Routing Transit Number against the modulo-10 checksum.
pub fn is_valid_aba_routing(routing9 : String) -> Bool {
  let chars = routing9.to_array()
  if chars.length() != 9 {
    return false
  }
  let prefix = slice_field(routing9, 0, 8)
  match aba_check_digit(prefix) {
    Ok(expected) => chars[8] == expected
    Err(_) => false
  }
}

///|
/// Parse the 8-digit numeric RDFI routing prefix used for NACHA Entry Hash accumulation.
pub fn routing_prefix8(routing9 : String) -> Int64? {
  let trimmed = trim_spaces(routing9)
  let chars = trimmed.to_array()
  if chars.length() < 8 {
    return None
  }
  parse_uint64_digits(slice_field(trimmed, 0, 8))
}
