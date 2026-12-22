///|
let entry_hash_mod : Int64 = 10_000_000_000L

///|
/// Recompute all BatchControl and FileControl totals, counts, Entry Hash (mod 10^10),
/// Block Count, and blocking padding metadata strictly from the file's records.
pub fn recompute_controls(file : @record.AchFile) -> @record.AchFile {
  let new_batches : Array[@record.Batch] = []
  let mut file_entry_addenda = 0
  let mut file_hash = 0L
  let mut file_debit = 0L
  let mut file_credit = 0L
  let mut non_padding_lines = 1 // FileHeader
  let mut has_adv = false

  for batch in file.batches {
    let mut b_count = 0
    let mut b_hash = 0L
    let mut b_debit = 0L
    let mut b_credit = 0L
    non_padding_lines += 1 // BatchHeader
    if batch.header.sec_code() == "ADV" {
      has_adv = true
    }
    for entry in batch.entries {
      b_count += 1 + entry.addenda.length()
      non_padding_lines += 1 + entry.addenda.length()
      match @spec.parse_uint64_digits(entry.detail.rdfi_identification()) {
        Some(prefix) => b_hash = (b_hash + prefix) % entry_hash_mod
        None => ()
      }
      let tx = entry.detail.transaction_code()
      let amt = entry.detail.amount()
      if @spec.is_debit_tx(tx) {
        b_debit += amt
      } else if @spec.is_credit_tx(tx) {
        b_credit += amt
      }
    }
    non_padding_lines += 1 // BatchControl
    let svc = batch.header.service_class_code()
    let odfi = batch.header.odfi_identification()
    let bnum = batch.header.batch_number()
    let comp_id = match batch.header {
      @record.BatchHeaderKind::Iat(_) => "          "
      @record.BatchHeaderKind::Standard(h) => h.company_identification
    }
    let new_control : @record.BatchControlKind = match batch.control {
      @record.BatchControlKind::Adv(old) =>
        @record.BatchControlKind::Adv({
          service_class_code: svc,
          entry_addenda_count: b_count,
          entry_hash: b_hash,
          total_debit: b_debit,
          total_credit: b_credit,
          ach_operator_data: old.ach_operator_data,
          odfi_identification: odfi,
          batch_number: bnum,
          line_num: non_padding_lines,
        })
      @record.BatchControlKind::Standard(old) =>
        @record.BatchControlKind::Standard({
          service_class_code: svc,
          entry_addenda_count: b_count,
          entry_hash: b_hash,
          total_debit: b_debit,
          total_credit: b_credit,
          company_identification: comp_id,
          message_auth_code: old.message_auth_code,
          reserved: old.reserved,
          odfi_identification: odfi,
          batch_number: bnum,
          line_num: non_padding_lines,
        })
    }
    new_batches.push({
      header: batch.header,
      entries: batch.entries,
      control: new_control,
    })
    file_entry_addenda += b_count
    file_hash = (file_hash + b_hash) % entry_hash_mod
    file_debit += b_debit
    file_credit += b_credit
  }

  non_padding_lines += 1 // FileControl
  let rem = non_padding_lines % @spec.blocking_factor
  let padding_lines = if rem == 0 { 0 } else { @spec.blocking_factor - rem }
  let total_lines = non_padding_lines + padding_lines
  let block_count = total_lines / @spec.blocking_factor

  let new_file_control : @record.FileControlKind = if has_adv {
    let reserved = match file.control {
      @record.FileControlKind::Adv(old) => old.reserved
      _ => @spec.repeat_char(' ', 23)
    }
    @record.FileControlKind::Adv({
      batch_count: new_batches.length(),
      block_count,
      entry_addenda_count: file_entry_addenda,
      entry_hash: file_hash,
      total_debit: file_debit,
      total_credit: file_credit,
      reserved,
      line_num: non_padding_lines,
    })
  } else {
    let reserved = match file.control {
      @record.FileControlKind::Standard(old) => old.reserved
      _ => @spec.repeat_char(' ', 39)
    }
    @record.FileControlKind::Standard({
      batch_count: new_batches.length(),
      block_count,
      entry_addenda_count: file_entry_addenda,
      entry_hash: file_hash,
      total_debit: file_debit,
      total_credit: file_credit,
      reserved,
      line_num: non_padding_lines,
    })
  }

  {
    header: file.header,
    batches: new_batches,
    control: new_file_control,
    padding_lines,
    total_lines,
  }
}
