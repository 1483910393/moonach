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
fn batch_group_key(hdr : @record.BatchHeaderKind) -> String {
  match hdr {
    @record.BatchHeaderKind::Standard(bh) =>
      "STD|\{bh.service_class_code}|\{bh.company_name}|\{bh.company_discretionary_data}|\{bh.company_identification}|\{bh.sec_code}|\{bh.company_entry_description}|\{bh.effective_entry_date}|\{bh.originator_status_code}|\{bh.odfi_identification}"
    @record.BatchHeaderKind::Iat(ih) =>
      "IAT|\{ih.service_class_code}|\{ih.foreign_exchange_indicator}|\{ih.foreign_exchange_ref_indicator}|\{ih.iso_destination_country}|\{ih.originator_identification}|\{ih.company_entry_description}|\{ih.iso_originating_currency}|\{ih.iso_destination_currency}|\{ih.effective_entry_date}|\{ih.originator_status_code}|\{ih.odfi_identification}"
  }
}

///|
fn rewrite_entry_trace(
  entry : @record.Entry,
  new_trace : String,
  new_seq7 : Int32,
) -> @record.Entry {
  let detail : @record.EntryDetailKind = match entry.detail {
    @record.EntryDetailKind::Standard(ed) =>
      @record.EntryDetailKind::Standard({ ..ed, trace_number: new_trace, })
    @record.EntryDetailKind::Iat(ie) =>
      @record.EntryDetailKind::Iat({ ..ie, trace_number: new_trace, })
    @record.EntryDetailKind::Adv(ae) =>
      @record.EntryDetailKind::Adv({
        ..ae,
        sequence_number: @spec.format_int32_zero(new_seq7 % 10000, 4),
      })
  }
  let addenda : Array[@record.Addenda] = []
  for add in entry.addenda {
    let updated : @record.Addenda = match add {
      @record.Addenda::A02(a) =>
        @record.Addenda::A02({ ..a, trace_number: new_trace, })
      @record.Addenda::A05(a) =>
        @record.Addenda::A05({ ..a, entry_detail_sequence: new_seq7, })
      @record.Addenda::A10(a) =>
        @record.Addenda::A10({ ..a, entry_detail_sequence: new_seq7, })
      @record.Addenda::A11(a) =>
        @record.Addenda::A11({ ..a, entry_detail_sequence: new_seq7, })
      @record.Addenda::A12(a) =>
        @record.Addenda::A12({ ..a, entry_detail_sequence: new_seq7, })
      @record.Addenda::A13(a) =>
        @record.Addenda::A13({ ..a, entry_detail_sequence: new_seq7, })
      @record.Addenda::A14(a) =>
        @record.Addenda::A14({ ..a, entry_detail_sequence: new_seq7, })
      @record.Addenda::A15(a) =>
        @record.Addenda::A15({ ..a, entry_detail_sequence: new_seq7, })
      @record.Addenda::A16(a) =>
        @record.Addenda::A16({ ..a, entry_detail_sequence: new_seq7, })
      @record.Addenda::A17(a) =>
        @record.Addenda::A17({ ..a, entry_detail_sequence: new_seq7, })
      @record.Addenda::A18(a) =>
        @record.Addenda::A18({ ..a, entry_detail_sequence: new_seq7, })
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
fn dedupe_batch_traces(
  odfi : String,
  entries : Array[@record.Entry],
) -> Array[@record.Entry] {
  let seen : Map[String, Bool] = Map([])
  let mut next_seq = 1
  for e in entries {
    let t = e.detail.trace_number()
    let tail = @spec.parse_int32_digits(@spec.slice_field(t, 8, 15)).unwrap_or(
      0,
    )
    if tail >= next_seq {
      next_seq = tail + 1
    }
  }
  let out : Array[@record.Entry] = []
  for e in entries {
    let t = e.detail.trace_number()
    if seen.contains(t) {
      let mut candidate = odfi + @spec.format_int32_zero(next_seq, 7)
      while seen.contains(candidate) {
        next_seq += 1
        candidate = odfi + @spec.format_int32_zero(next_seq, 7)
      }
      seen.set(candidate, true)
      out.push(rewrite_entry_trace(e, candidate, next_seq))
      next_seq += 1
    } else {
      seen.set(t, true)
      out.push(e)
    }
  }
  out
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
  Ok(recompute_controls(combined))
}

///|
/// Consolidate batches that share identical NACHA batch header attributes, deduplicating trace numbers
/// and recomputing all BatchControl and FileControl totals.
pub fn flatten_batches(file : @record.AchFile) -> @record.AchFile {
  let key_to_idx : Map[String, Int32] = Map([])
  let grouped_headers : Array[@record.BatchHeaderKind] = []
  let grouped_controls : Array[@record.BatchControlKind] = []
  let grouped_entries : Array[Array[@record.Entry]] = []

  for b in file.batches {
    let key = batch_group_key(b.header)
    match key_to_idx.get(key) {
      Some(idx) =>
        for e in b.entries {
          grouped_entries[idx].push(e)
        }
      None => {
        let idx = grouped_headers.length()
        key_to_idx.set(key, idx)
        grouped_headers.push(b.header)
        grouped_controls.push(b.control)
        let arr : Array[@record.Entry] = []
        for e in b.entries {
          arr.push(e)
        }
        grouped_entries.push(arr)
      }
    }
  }

  let new_batches : Array[@record.Batch] = []
  for i = 0; i < grouped_headers.length(); i = i + 1 {
    let odfi = grouped_headers[i].odfi_identification()
    let entries = dedupe_batch_traces(odfi, grouped_entries[i])
    let batch : @record.Batch = {
      header: grouped_headers[i],
      entries,
      control: grouped_controls[i],
    }
    new_batches.push(renumber_batch(batch, i + 1))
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
