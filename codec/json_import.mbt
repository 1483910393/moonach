///|
fn j_err(msg : String) -> @record.ParseError {
  @record.ParseError::new(1, 1, "JSON decode error: \{msg}")
}

///|
fn get_obj(
  j : Json,
  ctx : String,
) -> Result[Map[String, Json], @record.ParseError] {
  match j {
    Object(m) => Ok(m)
    _ => Err(j_err("expected JSON object for \{ctx}"))
  }
}

///|
fn get_arr(j : Json, ctx : String) -> Result[Array[Json], @record.ParseError] {
  match j {
    Array(a) => Ok(a)
    _ => Err(j_err("expected JSON array for \{ctx}"))
  }
}

///|
fn get_str_opt(
  m : Map[String, Json],
  key : String,
  width : Int32,
  default : String,
) -> String raise InvalidField {
  match m.get(key) {
    None => default
    Some(String(s)) => {
      if s.length() > width || !@spec.is_ascii_printable(s) {
        raise InvalidField(
          "'\{key}' must fit \{width} printable ASCII characters",
        )
      }
      s
    }
    _ => raise InvalidField("expected a string for '\{key}'")
  }
}

///|
fn get_str_req(
  m : Map[String, Json],
  key : String,
  ctx : String,
) -> Result[String, @record.ParseError] {
  match m.get(key) {
    Some(String(s)) => Ok(s)
    _ => Err(j_err("missing string field '\{key}' in \{ctx}"))
  }
}

///|
priv suberror InvalidField {
  InvalidField(String)
}

///|
/// Read the original decimal token. A Double can round an ADV total or an
/// Addenda10 amount before we check its width and integer range.
fn get_uint(
  m : Map[String, Json],
  key : String,
  width : Int32,
  default? : Int64,
  path~ : String = "",
) -> Int64 raise InvalidField {
  let raw = match m.get(key) {
    Some(Number(_, repr=Some(s))) | Some(String(s)) => s
    None =>
      match default {
        Some(v) => return v
        None => raise InvalidField("missing '\{path}\{key}'")
      }
    _ => raise InvalidField("expected integer digits for '\{path}\{key}'")
  }
  if raw.length() > width {
    raise InvalidField("'\{path}\{key}' exceeds \{width} digits")
  }
  match @spec.parse_uint64_digits(raw) {
    Some(n) => n
    None =>
      raise InvalidField(
        "'\{path}\{key}' must be a non-negative Int64 in decimal digits",
      )
  }
}

///|
fn get_i32_opt(
  m : Map[String, Json],
  key : String,
  width : Int32,
  default : Int32,
) -> Int32 raise InvalidField {
  // Every Int32 record field in the ACH layouts has at most eight digits.
  get_uint(m, key, width, default=default.to_int64()).to_int()
}

///|
fn decode_addenda_json(
  j : Json,
  line_num : Int32,
) -> Result[@record.Addenda, @record.ParseError] raise InvalidField {
  let m = match get_obj(j, "addenda") {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let tc = match get_str_req(m, "type_code", "addenda") {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  match tc {
    "02" =>
      Ok(
        @record.Addenda::A02({
          reference_info_1: get_str_opt(m, "reference_info_1", 7, ""),
          reference_info_2: get_str_opt(m, "reference_info_2", 3, ""),
          terminal_id_code: get_str_opt(m, "terminal_id_code", 6, ""),
          transaction_serial: get_str_opt(m, "transaction_serial", 6, ""),
          transaction_date: get_str_opt(m, "transaction_date", 4, ""),
          auth_code_or_exp: get_str_opt(m, "auth_code_or_exp", 6, ""),
          terminal_location: get_str_opt(m, "terminal_location", 27, ""),
          terminal_city: get_str_opt(m, "terminal_city", 15, ""),
          terminal_state: get_str_opt(m, "terminal_state", 2, ""),
          trace_number: get_str_opt(m, "trace_number", 15, ""),
          line_num,
        }),
      )
    "05" =>
      Ok(
        @record.Addenda::A05({
          payment_related_info: get_str_opt(m, "payment_related_info", 80, ""),
          sequence_number: get_i32_opt(m, "sequence_number", 4, 1),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 7, 1),
          line_num,
        }),
      )
    "10" =>
      Ok(
        @record.Addenda::A10({
          transaction_type_code: get_str_opt(m, "transaction_type_code", 3, ""),
          foreign_payment_amount: get_uint(m, "foreign_payment_amount", 18),
          foreign_trace_number: get_str_opt(m, "foreign_trace_number", 22, ""),
          receiving_name: get_str_opt(m, "receiving_name", 35, ""),
          reserved: get_str_opt(m, "reserved", 6, "      "),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 7, 1),
          line_num,
        }),
      )
    "11" =>
      Ok(
        @record.Addenda::A11({
          originator_name: get_str_opt(m, "originator_name", 35, ""),
          originator_street_address: get_str_opt(
            m, "originator_street_address", 35, "",
          ),
          reserved: get_str_opt(m, "reserved", 14, @spec.repeat_char(' ', 14)),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 7, 1),
          line_num,
        }),
      )
    "12" =>
      Ok(
        @record.Addenda::A12({
          originator_city_state: get_str_opt(m, "originator_city_state", 35, ""),
          originator_country_postal: get_str_opt(
            m, "originator_country_postal", 35, "",
          ),
          reserved: get_str_opt(m, "reserved", 14, @spec.repeat_char(' ', 14)),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 7, 1),
          line_num,
        }),
      )
    "13" =>
      Ok(
        @record.Addenda::A13({
          odfi_name: get_str_opt(m, "odfi_name", 35, ""),
          odfi_id_qualifier: get_str_opt(m, "odfi_id_qualifier", 2, ""),
          odfi_identification: get_str_opt(m, "odfi_identification", 34, ""),
          odfi_branch_country: get_str_opt(m, "odfi_branch_country", 3, ""),
          reserved: get_str_opt(m, "reserved", 10, @spec.repeat_char(' ', 10)),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 7, 1),
          line_num,
        }),
      )
    "14" =>
      Ok(
        @record.Addenda::A14({
          rdfi_name: get_str_opt(m, "rdfi_name", 35, ""),
          rdfi_id_qualifier: get_str_opt(m, "rdfi_id_qualifier", 2, ""),
          rdfi_identification: get_str_opt(m, "rdfi_identification", 34, ""),
          rdfi_branch_country: get_str_opt(m, "rdfi_branch_country", 3, ""),
          reserved: get_str_opt(m, "reserved", 10, @spec.repeat_char(' ', 10)),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 7, 1),
          line_num,
        }),
      )
    "15" =>
      Ok(
        @record.Addenda::A15({
          receiver_id_number: get_str_opt(m, "receiver_id_number", 15, ""),
          receiver_street_address: get_str_opt(
            m, "receiver_street_address", 35, "",
          ),
          reserved: get_str_opt(m, "reserved", 34, @spec.repeat_char(' ', 34)),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 7, 1),
          line_num,
        }),
      )
    "16" =>
      Ok(
        @record.Addenda::A16({
          receiver_city_state: get_str_opt(m, "receiver_city_state", 35, ""),
          receiver_country_postal: get_str_opt(
            m, "receiver_country_postal", 35, "",
          ),
          reserved: get_str_opt(m, "reserved", 14, @spec.repeat_char(' ', 14)),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 7, 1),
          line_num,
        }),
      )
    "17" =>
      Ok(
        @record.Addenda::A17({
          payment_related_info: get_str_opt(m, "payment_related_info", 80, ""),
          sequence_number: get_i32_opt(m, "sequence_number", 4, 1),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 7, 1),
          line_num,
        }),
      )
    "18" =>
      Ok(
        @record.Addenda::A18({
          foreign_correspondent_name: get_str_opt(
            m, "foreign_correspondent_name", 35, "",
          ),
          id_qualifier: get_str_opt(m, "id_qualifier", 2, ""),
          id_number: get_str_opt(m, "id_number", 34, ""),
          branch_country: get_str_opt(m, "branch_country", 3, ""),
          reserved: get_str_opt(m, "reserved", 6, "      "),
          sequence_number: get_i32_opt(m, "sequence_number", 4, 1),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 7, 1),
          line_num,
        }),
      )
    "98" =>
      Ok(
        @record.Addenda::A98({
          change_code: get_str_opt(m, "change_code", 3, ""),
          original_trace: get_str_opt(m, "original_trace", 15, ""),
          reserved1: get_str_opt(m, "reserved1", 6, "      "),
          original_dfi: get_str_opt(m, "original_dfi", 8, ""),
          corrected_data: get_str_opt(m, "corrected_data", 29, ""),
          reserved2: get_str_opt(m, "reserved2", 15, @spec.repeat_char(' ', 15)),
          trace_number: get_str_opt(m, "trace_number", 15, ""),
          line_num,
        }),
      )
    "99" =>
      Ok(
        @record.Addenda::A99({
          return_code: get_str_opt(m, "return_code", 3, ""),
          original_trace: get_str_opt(m, "original_trace", 15, ""),
          date_of_death: get_str_opt(m, "date_of_death", 6, "      "),
          original_dfi: get_str_opt(m, "original_dfi", 8, ""),
          addenda_information: get_str_opt(m, "addenda_information", 44, ""),
          trace_number: get_str_opt(m, "trace_number", 15, ""),
          line_num,
        }),
      )
    _ => Err(j_err("unsupported addenda type_code '\{tc}'"))
  }
}

///|
/// Parse a structured JSON representation back into a `@record.AchFile`.
/// Amounts use unsigned decimal integer tokens or digit strings, in cents.
/// When control objects are omitted, BatchControl and FileControl totals are automatically recomputed.
pub fn from_json(input : String) -> Result[@record.AchFile, @record.ParseError] {
  let root_val = @json.parse(
    input,
    preserve_number_repr=true,
    reject_duplicate_keys=true,
  ) catch {
    err => return Err(j_err("invalid JSON syntax: \{err}"))
  }
  decode_file_json(root_val) catch {
    InvalidField(message) => Err(j_err(message))
  }
}

///|
fn decode_file_json(
  root_val : Json,
) -> Result[@record.AchFile, @record.ParseError] raise InvalidField {
  let root = match get_obj(root_val, "root") {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let fh_json = match root.get("file_header") {
    Some(v) => v
    None => return Err(j_err("missing 'file_header' object"))
  }
  let fh_m = match get_obj(fh_json, "file_header") {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let dest_raw = get_str_opt(fh_m, "immediate_destination", 10, "")
  let orig_raw = get_str_opt(fh_m, "immediate_origin", 10, "")
  let header : @record.FileHeader = {
    priority_code: get_str_opt(fh_m, "priority_code", 2, "01"),
    immediate_destination: if dest_raw.length() == 9 {
      " " + dest_raw
    } else {
      @spec.pad_left_space(dest_raw, 10)
    },
    immediate_origin: if orig_raw.length() == 9 {
      " " + orig_raw
    } else {
      @spec.pad_left_space(orig_raw, 10)
    },
    file_creation_date: get_str_opt(fh_m, "file_creation_date", 6, ""),
    file_creation_time: get_str_opt(fh_m, "file_creation_time", 4, "    "),
    file_id_modifier: get_str_opt(fh_m, "file_id_modifier", 1, "A"),
    record_size: get_str_opt(fh_m, "record_size", 3, "094"),
    blocking_factor: get_str_opt(fh_m, "blocking_factor", 2, "10"),
    format_code: get_str_opt(fh_m, "format_code", 1, "1"),
    immediate_destination_name: @spec.pad_right(
      get_str_opt(fh_m, "immediate_destination_name", 23, ""),
      23,
    ),
    immediate_origin_name: @spec.pad_right(
      get_str_opt(fh_m, "immediate_origin_name", 23, ""),
      23,
    ),
    reference_code: @spec.pad_right(
      get_str_opt(fh_m, "reference_code", 8, ""),
      8,
    ),
    line_num: 1,
  }

  let batches_json = match root.get("batches") {
    Some(v) =>
      match get_arr(v, "batches") {
        Ok(a) => a
        Err(e) => return Err(e)
      }
    None => return Err(j_err("missing 'batches' array"))
  }

  let batches : Array[@record.Batch] = []
  let mut line_num = 1
  let mut needs_recompute = false

  for bi, bj in batches_json {
    let bm = match get_obj(bj, "batch[\{bi}]") {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    line_num += 1
    let sec_code = get_str_opt(bm, "sec_code", 3, "PPD")
    let expected_header = if sec_code == "IAT" { "iat" } else { "standard" }
    if get_str_opt(bm, "kind", 8, expected_header) != expected_header {
      return Err(j_err("batches[\{bi}].kind does not match sec_code"))
    }
    let svc = get_i32_opt(bm, "service_class_code", 3, 200)
    let bnum = get_i32_opt(bm, "batch_number", 7, bi + 1)
    let odfi = get_str_opt(bm, "odfi_identification", 8, "")
    let bh : @record.BatchHeaderKind = if sec_code == "IAT" {
      @record.BatchHeaderKind::Iat({
        service_class_code: svc,
        iat_indicator: @spec.pad_right(
          get_str_opt(bm, "iat_indicator", 16, ""),
          16,
        ),
        foreign_exchange_indicator: get_str_opt(
          bm, "foreign_exchange_indicator", 2, "FF",
        ),
        foreign_exchange_ref_indicator: get_str_opt(
          bm, "foreign_exchange_ref_indicator", 1, " ",
        ),
        foreign_exchange_reference: @spec.pad_right(
          get_str_opt(bm, "foreign_exchange_reference", 15, ""),
          15,
        ),
        iso_destination_country: get_str_opt(
          bm, "iso_destination_country", 2, "US",
        ),
        originator_identification: @spec.pad_right(
          get_str_opt(bm, "originator_identification", 10, ""),
          10,
        ),
        sec_code: "IAT",
        company_entry_description: @spec.pad_right(
          get_str_opt(bm, "company_entry_description", 10, ""),
          10,
        ),
        iso_originating_currency: get_str_opt(
          bm, "iso_originating_currency", 3, "USD",
        ),
        iso_destination_currency: get_str_opt(
          bm, "iso_destination_currency", 3, "USD",
        ),
        effective_entry_date: get_str_opt(
          bm, "effective_entry_date", 6, "      ",
        ),
        settlement_date: @spec.pad_right(
          get_str_opt(bm, "settlement_date", 3, ""),
          3,
        ),
        originator_status_code: get_str_opt(
          bm, "originator_status_code", 1, "1",
        ),
        odfi_identification: odfi,
        batch_number: bnum,
        line_num,
      })
    } else {
      @record.BatchHeaderKind::Standard({
        service_class_code: svc,
        company_name: @spec.pad_right(
          get_str_opt(bm, "company_name", 16, ""),
          16,
        ),
        company_discretionary_data: @spec.pad_right(
          get_str_opt(bm, "company_discretionary_data", 20, ""),
          20,
        ),
        company_identification: @spec.pad_right(
          get_str_opt(bm, "company_identification", 10, ""),
          10,
        ),
        sec_code,
        company_entry_description: @spec.pad_right(
          get_str_opt(bm, "company_entry_description", 10, ""),
          10,
        ),
        company_descriptive_date: @spec.pad_right(
          get_str_opt(bm, "company_descriptive_date", 6, ""),
          6,
        ),
        effective_entry_date: get_str_opt(
          bm, "effective_entry_date", 6, "      ",
        ),
        settlement_date: @spec.pad_right(
          get_str_opt(bm, "settlement_date", 3, ""),
          3,
        ),
        originator_status_code: get_str_opt(
          bm,
          "originator_status_code",
          1,
          if sec_code == "ADV" {
            "0"
          } else {
            "1"
          },
        ),
        odfi_identification: odfi,
        batch_number: bnum,
        line_num,
      })
    }

    let entries_json = match bm.get("entries") {
      Some(v) =>
        match get_arr(v, "batch[\{bi}].entries") {
          Ok(a) => a
          Err(e) => return Err(e)
        }
      None => []
    }
    let entries : Array[@record.Entry] = []
    for ei, ej in entries_json {
      let em = match get_obj(ej, "batch[\{bi}].entries[\{ei}]") {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      line_num += 1
      let e_line = line_num
      let add_arr = match em.get("addenda") {
        Some(v) =>
          match get_arr(v, "addenda") {
            Ok(a) => a
            Err(e) => return Err(e)
          }
        None => []
      }
      let addenda : Array[@record.Addenda] = []
      for aj in add_arr {
        line_num += 1
        match decode_addenda_json(aj, line_num) {
          Ok(a) => addenda.push(a)
          Err(e) => return Err(e)
        }
      }
      let ekind = if sec_code == "IAT" {
        "iat"
      } else if sec_code == "ADV" {
        "adv"
      } else {
        "standard"
      }
      if get_str_opt(em, "kind", 8, ekind) != ekind {
        return Err(
          j_err("batches[\{bi}].entries[\{ei}].kind does not match sec_code"),
        )
      }
      let amount = get_uint(
        em,
        "amount",
        if ekind == "adv" {
          12
        } else {
          10
        },
        path="batches[\{bi}].entries[\{ei}].",
      )
      let default_ind = if addenda.is_empty() { 0 } else { 1 }
      let detail : @record.EntryDetailKind = if ekind == "iat" {
        @record.EntryDetailKind::Iat({
          transaction_code: get_i32_opt(em, "transaction_code", 2, 22),
          rdfi_identification: get_str_opt(em, "rdfi_identification", 8, ""),
          check_digit: get_str_opt(em, "check_digit", 1, ""),
          addenda_records_count: get_i32_opt(
            em,
            "addenda_records_count",
            4,
            addenda.length(),
          ),
          reserved1: @spec.pad_right(get_str_opt(em, "reserved1", 13, ""), 13),
          amount,
          dfi_account_number: @spec.pad_right(
            get_str_opt(em, "dfi_account_number", 35, ""),
            35,
          ),
          reserved2: @spec.pad_right(get_str_opt(em, "reserved2", 2, ""), 2),
          ofac_screening_indicator: get_str_opt(
            em, "ofac_screening_indicator", 1, " ",
          ),
          secondary_ofac_indicator: get_str_opt(
            em, "secondary_ofac_indicator", 1, " ",
          ),
          addenda_indicator: get_i32_opt(
            em, "addenda_indicator", 1, default_ind,
          ),
          trace_number: get_str_opt(em, "trace_number", 15, ""),
          line_num: e_line,
        })
      } else if ekind == "adv" {
        @record.EntryDetailKind::Adv({
          transaction_code: get_i32_opt(em, "transaction_code", 2, 81),
          rdfi_identification: get_str_opt(em, "rdfi_identification", 8, ""),
          check_digit: get_str_opt(em, "check_digit", 1, ""),
          dfi_account_number: @spec.pad_right(
            get_str_opt(em, "dfi_account_number", 15, ""),
            15,
          ),
          amount,
          advice_routing_number: get_str_opt(em, "advice_routing_number", 9, ""),
          file_identification: @spec.pad_right(
            get_str_opt(em, "file_identification", 5, ""),
            5,
          ),
          ach_operator_data: get_str_opt(em, "ach_operator_data", 1, " "),
          individual_name: @spec.pad_right(
            get_str_opt(em, "individual_name", 22, ""),
            22,
          ),
          discretionary_data: @spec.pad_right(
            get_str_opt(em, "discretionary_data", 2, ""),
            2,
          ),
          addenda_indicator: get_i32_opt(
            em, "addenda_indicator", 1, default_ind,
          ),
          ach_operator_routing: get_str_opt(em, "ach_operator_routing", 8, ""),
          julian_day: get_str_opt(em, "julian_day", 3, ""),
          sequence_number: get_str_opt(em, "sequence_number", 4, ""),
          line_num: e_line,
        })
      } else {
        @record.EntryDetailKind::Standard({
          transaction_code: get_i32_opt(em, "transaction_code", 2, 22),
          rdfi_identification: get_str_opt(em, "rdfi_identification", 8, ""),
          check_digit: get_str_opt(em, "check_digit", 1, ""),
          dfi_account_number: @spec.pad_right(
            get_str_opt(em, "dfi_account_number", 17, ""),
            17,
          ),
          amount,
          identification_number: @spec.pad_right(
            get_str_opt(em, "identification_number", 15, ""),
            15,
          ),
          individual_name: @spec.pad_right(
            get_str_opt(em, "individual_name", 22, ""),
            22,
          ),
          discretionary_data: @spec.pad_right(
            get_str_opt(em, "discretionary_data", 2, ""),
            2,
          ),
          addenda_indicator: get_i32_opt(
            em, "addenda_indicator", 1, default_ind,
          ),
          trace_number: get_str_opt(em, "trace_number", 15, ""),
          line_num: e_line,
        })
      }
      entries.push({ detail, addenda, })
    }

    line_num += 1
    let control : @record.BatchControlKind = match bm.get("control") {
      Some(cj) => {
        let cm = match get_obj(cj, "batch[\{bi}].control") {
          Ok(v) => v
          Err(e) => return Err(e)
        }
        let ckind = if sec_code == "ADV" { "adv" } else { "standard" }
        if get_str_opt(cm, "kind", 8, ckind) != ckind {
          return Err(
            j_err("batches[\{bi}].control.kind does not match sec_code"),
          )
        }
        if ckind == "adv" {
          @record.BatchControlKind::Adv({
            service_class_code: get_i32_opt(cm, "service_class_code", 3, svc),
            entry_addenda_count: get_i32_opt(cm, "entry_addenda_count", 6, 0),
            entry_hash: get_uint(cm, "entry_hash", 10, default=0L),
            total_debit: get_uint(cm, "total_debit", 20),
            total_credit: get_uint(cm, "total_credit", 20),
            ach_operator_data: @spec.pad_right(
              get_str_opt(cm, "ach_operator_data", 19, ""),
              19,
            ),
            odfi_identification: get_str_opt(cm, "odfi_identification", 8, odfi),
            batch_number: get_i32_opt(cm, "batch_number", 7, bnum),
            line_num,
          })
        } else {
          @record.BatchControlKind::Standard({
            service_class_code: get_i32_opt(cm, "service_class_code", 3, svc),
            entry_addenda_count: get_i32_opt(cm, "entry_addenda_count", 6, 0),
            entry_hash: get_uint(cm, "entry_hash", 10, default=0L),
            total_debit: get_uint(cm, "total_debit", 12),
            total_credit: get_uint(cm, "total_credit", 12),
            company_identification: @spec.pad_right(
              get_str_opt(cm, "company_identification", 10, ""),
              10,
            ),
            message_auth_code: @spec.pad_right(
              get_str_opt(cm, "message_auth_code", 19, ""),
              19,
            ),
            reserved: @spec.pad_right(get_str_opt(cm, "reserved", 6, ""), 6),
            odfi_identification: get_str_opt(cm, "odfi_identification", 8, odfi),
            batch_number: get_i32_opt(cm, "batch_number", 7, bnum),
            line_num,
          })
        }
      }
      None => {
        needs_recompute = true
        if sec_code == "ADV" {
          @record.BatchControlKind::Adv({
            service_class_code: svc,
            entry_addenda_count: 0,
            entry_hash: 0L,
            total_debit: 0L,
            total_credit: 0L,
            ach_operator_data: @spec.repeat_char(' ', 19),
            odfi_identification: odfi,
            batch_number: bnum,
            line_num,
          })
        } else {
          @record.BatchControlKind::Standard({
            service_class_code: svc,
            entry_addenda_count: 0,
            entry_hash: 0L,
            total_debit: 0L,
            total_credit: 0L,
            company_identification: bh.company_identification(),
            message_auth_code: @spec.repeat_char(' ', 19),
            reserved: @spec.repeat_char(' ', 6),
            odfi_identification: odfi,
            batch_number: bnum,
            line_num,
          })
        }
      }
    }
    batches.push({ header: bh, entries, control, })
  }

  line_num += 1
  let file_control : @record.FileControlKind = match root.get("file_control") {
    Some(fcj) => {
      let fcm = match get_obj(fcj, "file_control") {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let fkind = if batches.any(fn(b) { b.header.sec_code() == "ADV" }) {
        "adv"
      } else {
        "standard"
      }
      if get_str_opt(fcm, "kind", 8, fkind) != fkind {
        return Err(j_err("file_control.kind does not match the batch layouts"))
      }
      if fkind == "adv" {
        @record.FileControlKind::Adv({
          batch_count: get_i32_opt(fcm, "batch_count", 6, batches.length()),
          block_count: get_i32_opt(fcm, "block_count", 6, 1),
          entry_addenda_count: get_i32_opt(fcm, "entry_addenda_count", 8, 0),
          entry_hash: get_uint(fcm, "entry_hash", 10, default=0L),
          total_debit: get_uint(fcm, "total_debit", 20),
          total_credit: get_uint(fcm, "total_credit", 20),
          reserved: @spec.pad_right(get_str_opt(fcm, "reserved", 23, ""), 23),
          line_num,
        })
      } else {
        @record.FileControlKind::Standard({
          batch_count: get_i32_opt(fcm, "batch_count", 6, batches.length()),
          block_count: get_i32_opt(fcm, "block_count", 6, 1),
          entry_addenda_count: get_i32_opt(fcm, "entry_addenda_count", 8, 0),
          entry_hash: get_uint(fcm, "entry_hash", 10, default=0L),
          total_debit: get_uint(fcm, "total_debit", 12),
          total_credit: get_uint(fcm, "total_credit", 12),
          reserved: @spec.pad_right(get_str_opt(fcm, "reserved", 39, ""), 39),
          line_num,
        })
      }
    }
    None => {
      needs_recompute = true
      @record.FileControlKind::Standard({
        batch_count: batches.length(),
        block_count: 1,
        entry_addenda_count: 0,
        entry_hash: 0L,
        total_debit: 0L,
        total_credit: 0L,
        reserved: @spec.repeat_char(' ', 39),
        line_num,
      })
    }
  }

  let rem = line_num % @spec.blocking_factor
  let padding_lines = if rem == 0 { 0 } else { @spec.blocking_factor - rem }
  let file : @record.AchFile = {
    header,
    batches,
    control: file_control,
    padding_lines,
    total_lines: line_num + padding_lines,
  }
  match file.check_amounts() {
    Some(e) => return Err(e)
    None => ()
  }
  if needs_recompute {
    Ok(recompute_controls(file))
  } else {
    Ok(file)
  }
}
