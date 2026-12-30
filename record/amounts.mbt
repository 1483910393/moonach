///|
let standard_total_max : Int64 = 999_999_999_999L

///|
/// The 20-digit ADV layout is wider than the nonnegative range of Int64.
let adv_total_max : Int64 = 9_223_372_036_854_775_807L

///|
fn total_fits(debit : Int64, credit : Int64, limit : Int64) -> Bool {
  debit >= 0L && debit <= limit && credit >= 0L && credit <= limit
}

///|
/// Return the first amount that cannot be represented by its record layout.
/// Check the supplied controls and the totals implied by entries separately:
/// a caller may intend to recompute stale controls after editing the entries.
pub fn AchFile::check_amounts(self : AchFile) -> ParseError? {
  let mut file_debit = 0L
  let mut file_credit = 0L
  let mut has_adv = false
  let mut line = 1
  for batch in self.batches {
    line += 1
    let sec = batch.header.sec_code()
    let adv = sec == "ADV"
    if adv {
      has_adv = true
    }
    let batch_limit = if adv { adv_total_max } else { standard_total_max }
    let mut debit = 0L
    let mut credit = 0L
    for entry in batch.entries {
      line += 1
      let detail = entry.detail
      let correct_layout = match detail {
        Adv(_) => adv
        Iat(_) => sec == "IAT"
        Standard(_) => !adv && sec != "IAT"
      }
      if !correct_layout {
        return Some(
          ParseError::new(
            line,
            1,
            "Entry layout does not match SEC code \{sec}",
          ),
        )
      }
      let value = detail.amount()
      let limit = if adv { 999_999_999_999L } else { 9_999_999_999L }
      if value < 0L || value > limit {
        let col = if adv { 28 } else { 30 }
        return Some(
          ParseError::new(line, col, "Amount must be in 0..\{limit} cents"),
        )
      }
      let tx = detail.transaction_code()
      if @spec.is_debit_tx(tx) {
        if value > batch_limit - debit {
          return Some(
            ParseError::new(
              line,
              1,
              "Batch debit total exceeds \{batch_limit} cents",
            ),
          )
        }
        debit += value
      } else if @spec.is_credit_tx(tx) {
        if value > batch_limit - credit {
          return Some(
            ParseError::new(
              line,
              1,
              "Batch credit total exceeds \{batch_limit} cents",
            ),
          )
        }
        credit += value
      }
      for addendum in entry.addenda {
        line += 1
        if addendum is A10(a) {
          if a.foreign_payment_amount < 0L ||
            a.foreign_payment_amount > 999_999_999_999_999_999L {
            return Some(
              ParseError::new(
                line, 7, "ForeignPaymentAmount must fit 18 digits",
              ),
            )
          }
        }
      }
    }
    line += 1
    let ctl = batch.control
    if (ctl is Adv(_)) != adv {
      return Some(
        ParseError::new(
          line,
          1,
          "Batch control layout does not match SEC code \{sec}",
        ),
      )
    }
    if !total_fits(ctl.total_debit(), ctl.total_credit(), batch_limit) {
      return Some(
        ParseError::new(
          line,
          21,
          "Batch control amounts must be in 0..\{batch_limit} cents",
        ),
      )
    }
    if debit > adv_total_max - file_debit ||
      credit > adv_total_max - file_credit {
      return Some(ParseError::new(line, 21, "File totals exceed Int64 range"))
    }
    file_debit += debit
    file_credit += credit
  }
  let file_limit = if has_adv { adv_total_max } else { standard_total_max }
  if !total_fits(file_debit, file_credit, file_limit) {
    return Some(
      ParseError::new(line + 1, 32, "File totals exceed \{file_limit} cents"),
    )
  }
  let ctl = self.control
  let control_limit = if ctl is Adv(_) {
    adv_total_max
  } else {
    standard_total_max
  }
  if !total_fits(ctl.total_debit(), ctl.total_credit(), control_limit) {
    return Some(
      ParseError::new(
        line + 1,
        32,
        "File control amounts must be in 0..\{control_limit} cents",
      ),
    )
  }
  None
}
