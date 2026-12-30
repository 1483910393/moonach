///|
fn renumber_batch(batch : @record.Batch, new_num : Int32) -> @record.Batch {
  let header : @record.BatchHeaderKind = match batch.header {
    @record.BatchHeaderKind::Standard(bh) =>
      @record.BatchHeaderKind::Standard({ ..bh, batch_number: new_num, })
    @record.BatchHeaderKind::Iat(ih) =>
      @record.BatchHeaderKind::Iat({ ..ih, batch_number: new_num, })
  }
  let control : @record.BatchControlKind = match batch.control {
    @record.BatchControlKind::Standard(bc) =>
      @record.BatchControlKind::Standard({ ..bc, batch_number: new_num, })
    @record.BatchControlKind::Adv(ac) =>
      @record.BatchControlKind::Adv({ ..ac, batch_number: new_num, })
  }
  { header, entries: batch.entries, control, }
}

///|
/// Compare the full typed header after clearing only the two position fields.
#derive(Eq)
priv struct BatchGroupKey {
  header : @record.BatchHeaderKind
}

///|
impl Hash for BatchGroupKey with fn hash_combine(self, hasher) {
  // Use the fixed-width record for hashing. Equality still checks every raw field.
  hasher.combine(self.header.to_line())
}

///|
fn batch_group_key(hdr : @record.BatchHeaderKind) -> BatchGroupKey {
  let header : @record.BatchHeaderKind = match hdr {
    @record.BatchHeaderKind::Standard(h) =>
      @record.BatchHeaderKind::Standard({ ..h, batch_number: 0, line_num: 0, })
    @record.BatchHeaderKind::Iat(h) =>
      @record.BatchHeaderKind::Iat({ ..h, batch_number: 0, line_num: 0, })
  }
  { header, }
}

///|
fn rewrite_entry_trace(
  entry : @record.Entry,
  new_trace : String,
  new_sequence : Int32,
) -> @record.Entry {
  let detail : @record.EntryDetailKind = match entry.detail {
    @record.EntryDetailKind::Standard(ed) =>
      @record.EntryDetailKind::Standard({ ..ed, trace_number: new_trace, })
    @record.EntryDetailKind::Iat(ie) =>
      @record.EntryDetailKind::Iat({ ..ie, trace_number: new_trace, })
    @record.EntryDetailKind::Adv(ae) =>
      @record.EntryDetailKind::Adv({
        ..ae,
        sequence_number: @spec.format_int32_zero(new_sequence, 4),
      })
  }
  let addenda : Array[@record.Addenda] = []
  for add in entry.addenda {
    let updated : @record.Addenda = match add {
      @record.Addenda::A02(a) =>
        @record.Addenda::A02({ ..a, trace_number: new_trace, })
      @record.Addenda::A05(a) =>
        @record.Addenda::A05({ ..a, entry_detail_sequence: new_sequence, })
      @record.Addenda::A10(a) =>
        @record.Addenda::A10({ ..a, entry_detail_sequence: new_sequence, })
      @record.Addenda::A11(a) =>
        @record.Addenda::A11({ ..a, entry_detail_sequence: new_sequence, })
      @record.Addenda::A12(a) =>
        @record.Addenda::A12({ ..a, entry_detail_sequence: new_sequence, })
      @record.Addenda::A13(a) =>
        @record.Addenda::A13({ ..a, entry_detail_sequence: new_sequence, })
      @record.Addenda::A14(a) =>
        @record.Addenda::A14({ ..a, entry_detail_sequence: new_sequence, })
      @record.Addenda::A15(a) =>
        @record.Addenda::A15({ ..a, entry_detail_sequence: new_sequence, })
      @record.Addenda::A16(a) =>
        @record.Addenda::A16({ ..a, entry_detail_sequence: new_sequence, })
      @record.Addenda::A17(a) =>
        @record.Addenda::A17({ ..a, entry_detail_sequence: new_sequence, })
      @record.Addenda::A18(a) =>
        @record.Addenda::A18({ ..a, entry_detail_sequence: new_sequence, })
      @record.Addenda::A98(a) =>
        @record.Addenda::A98({ ..a, trace_number: new_trace, })
      @record.Addenda::A99(a) =>
        @record.Addenda::A99({ ..a, trace_number: new_trace, })
    }
    addenda.push(updated)
  }
  { detail, addenda, }
}

///|
/// ADV assigns four digits independently for each operator routing and Julian day.
/// Standard and IAT traces have seven sequence digits following the ODFI.
fn trace_range(
  detail : @record.EntryDetailKind,
  odfi : String,
) -> (String, Int32, Int32) {
  match detail {
    @record.EntryDetailKind::Adv(a) =>
      (a.ach_operator_routing + a.julian_day, 4, 9_999)
    _ => (odfi, 7, 9_999_999)
  }
}

///|
fn dedupe_batch_traces(
  odfi : String,
  entries : Array[@record.Entry],
) -> Array[@record.Entry]? {
  // Reserve all input traces up front. A false value means the first occurrence
  // has yet to be emitted, so an earlier duplicate cannot take its number.
  let emitted : Map[String, Bool] = Map([])
  let next_by_prefix : Map[String, Int32] = Map([])
  for entry in entries {
    let trace = entry.detail.trace_number()
    emitted.set(trace, false)
    let (prefix, width, _) = trace_range(entry.detail, odfi)
    let suffix = @spec.slice_field(trace, 15 - width, 15)
    let seq = @spec.parse_int32_digits(suffix).unwrap_or(0)
    if seq >= next_by_prefix.get_or_default(prefix, 1) {
      next_by_prefix.set(prefix, seq + 1)
    }
  }
  let out : Array[@record.Entry] = []
  for entry in entries {
    let trace = entry.detail.trace_number()
    if !emitted[trace] {
      emitted.set(trace, true)
      out.push(entry)
      continue
    }
    let (prefix, width, limit) = trace_range(entry.detail, odfi)
    let next = next_by_prefix.get_or_default(prefix, 1)
    let first = if next > limit { 1 } else { next }
    let mut seq = first
    let mut candidate = prefix + @spec.format_int32_zero(seq, width)
    while emitted.contains(candidate) {
      seq = if seq == limit { 1 } else { seq + 1 }
      if seq == first {
        return None
      }
      candidate = prefix + @spec.format_int32_zero(seq, width)
    }
    emitted.set(candidate, true)
    next_by_prefix.set(prefix, seq + 1)
    out.push(rewrite_entry_trace(entry, candidate, seq))
  }
  Some(out)
}

///|
/// Merge multiple ACH files into a single valid ACH file, renumbering batches and recomputing controls.
pub fn merge_files(
  files : Array[@record.AchFile],
) -> Result[@record.AchFile, String] {
  if files.is_empty() {
    return Err("merge_files requires at least one ACH file")
  }
  let first = files[0]
  let merged_batches : Array[@record.Batch] = []
  let mut bnum = 1
  for f in files {
    for b in f.batches {
      merged_batches.push(renumber_batch(b, bnum))
      bnum += 1
    }
  }
  let combined : @record.AchFile = {
    header: first.header,
    batches: merged_batches,
    control: first.control,
    padding_lines: 0,
    total_lines: 0,
  }
  if combined.check_amounts() is Some(err) {
    return Err(err.format_human())
  }
  Ok(recompute_controls(combined))
}

///|
/// Consolidate batches that share identical NACHA batch header attributes, deduplicating trace numbers
/// and recomputing all BatchControl and FileControl totals.
/// Groups that exhaust the available trace numbers retain their original batches.
pub fn flatten_batches(file : @record.AchFile) -> @record.AchFile {
  let groups : Map[BatchGroupKey, Array[@record.Entry]] = Map([])
  for b in file.batches {
    let entries = groups.get_or_init(batch_group_key(b.header), fn() { [] })
    for entry in b.entries {
      entries.push(entry)
    }
  }

  // Emit merged groups at their first occurrence. If any prefix is full,
  // keep every original batch of that group in its original relative order.
  let keep_separate : Map[BatchGroupKey, Bool] = Map([])
  let new_batches : Array[@record.Batch] = []
  for b in file.batches {
    let key = batch_group_key(b.header)
    let batch = match groups.remove_and_get(key) {
      Some(group) =>
        match dedupe_batch_traces(b.header.odfi_identification(), group) {
          Some(entries) => { ..b, entries, }
          None => {
            keep_separate.set(key, true)
            b
          }
        }
      None if keep_separate.contains(key) => b
      None => continue
    }
    new_batches.push(renumber_batch(batch, new_batches.length() + 1))
  }
  let combined : @record.AchFile = {
    header: file.header,
    batches: new_batches,
    control: file.control,
    padding_lines: 0,
    total_lines: 0,
  }
  recompute_controls(combined)
}

///|
/// Split an ACH file into separate valid ACH files grouped by SEC code, preserving first-seen order.
pub fn split_by_sec(file : @record.AchFile) -> Array[(String, @record.AchFile)] {
  let sec_order : Array[String] = []
  let sec_map : Map[String, Array[@record.Batch]] = Map([])
  for b in file.batches {
    let sc = b.header.sec_code()
    match sec_map.get(sc) {
      Some(arr) => arr.push(b)
      None => {
        sec_order.push(sc)
        sec_map.set(sc, [b])
      }
    }
  }
  let out : Array[(String, @record.AchFile)] = []
  for sc in sec_order {
    let raw_batches = sec_map.get(sc).unwrap()
    let renumbered : Array[@record.Batch] = []
    for i, b in raw_batches {
      renumbered.push(renumber_batch(b, i + 1))
    }
    let sub : @record.AchFile = {
      header: file.header,
      batches: renumbered,
      control: file.control,
      padding_lines: 0,
      total_lines: 0,
    }
    out.push((sc, recompute_controls(sub)))
  }
  out
}
