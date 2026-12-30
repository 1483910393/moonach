///|
/// A two-digit year is interpreted in 2000..2099. Without a year, February
/// 29 can be valid (for example the transaction date on Addenda02).
fn valid_day(month : Int32, day : Int32, leap : Bool) -> Bool {
  let last = match month {
    2 => if leap { 29 } else { 28 }
    4 | 6 | 9 | 11 => 30
    1 | 3 | 5 | 7 | 8 | 10 | 12 => 31
    _ => 0
  }
  day >= 1 && day <= last
}

///|
fn is_valid_yymmdd(s : String) -> Bool {
  if s.length() != 6 || !@spec.is_all_digits(s) {
    return false
  }
  let ymd = @spec.parse_int32_digits(s).unwrap()
  valid_day(ymd / 100 % 100, ymd % 100, ymd / 10000 % 4 == 0)
}

///|
fn is_valid_mmdd(s : String) -> Bool {
  if s.length() != 4 || !@spec.is_all_digits(s) {
    return false
  }
  let md = @spec.parse_int32_digits(s).unwrap()
  valid_day(md / 100, md % 100, true)
}

///|
fn is_valid_julian_day(s : String) -> Bool {
  if !@spec.is_all_digits(s) || s.length() != 3 {
    return false
  }
  let day = @spec.parse_int32_digits(s).unwrap_or(0)
  day >= 1 && day <= 366
}

///|
fn is_valid_hhmm_or_blank(s : String) -> Bool {
  if @spec.trim_spaces(s).is_empty() {
    return true
  }
  if !@spec.is_all_digits(s) || s.length() != 4 {
    return false
  }
  let hh = @spec.parse_int32_digits(@spec.slice_field(s, 0, 2)).unwrap_or(99)
  let mm = @spec.parse_int32_digits(@spec.slice_field(s, 2, 4)).unwrap_or(99)
  hh >= 0 && hh <= 23 && mm >= 0 && mm <= 59
}

///|
fn is_valid_file_id_modifier(s : String) -> Bool {
  let chars = s.to_array()
  if chars.length() != 1 {
    return false
  }
  let ch = chars[0]
  (ch >= 'A' && ch <= 'Z') || (ch >= '0' && ch <= '9')
}
