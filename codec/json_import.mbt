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
fn get_str_opt(m : Map[String, Json], key : String, default : String) -> String {
  match m.get(key) {
    Some(String(s)) => s
    _ => default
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
fn json_to_int64(j : Json) -> Int64? {
  match j {
    Number(n, repr=Some(raw)) =>
      match @spec.parse_uint64_digits(raw) {
        Some(v) => Some(v)
        None => Some(n.to_int64())
      }
    Number(n, repr=None) => Some(n.to_int64())
    String(s) => @spec.parse_uint64_digits(s)
    _ => None
  }
}

///|
fn get_i32_opt(m : Map[String, Json], key : String, default : Int32) -> Int32 {
  match m.get(key) {
    Some(v) =>
      match json_to_int64(v) {
        Some(x) => x.to_int()
        None => default
      }
    None => default
  }
}

///|
fn get_i64_opt(m : Map[String, Json], key : String, default : Int64) -> Int64 {
  match m.get(key) {
    Some(v) => json_to_int64(v).unwrap_or(default)
    None => default
  }
}

///|
fn decode_addenda_json(
  j : Json,
  line_num : Int32,
) -> Result[@record.Addenda, @record.ParseError] {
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
          reference_info_1: get_str_opt(m, "reference_info_1", ""),
          reference_info_2: get_str_opt(m, "reference_info_2", ""),
          terminal_id_code: get_str_opt(m, "terminal_id_code", ""),
          transaction_serial: get_str_opt(m, "transaction_serial", ""),
          transaction_date: get_str_opt(m, "transaction_date", ""),
          auth_code_or_exp: get_str_opt(m, "auth_code_or_exp", ""),
          terminal_location: get_str_opt(m, "terminal_location", ""),
          terminal_city: get_str_opt(m, "terminal_city", ""),
          terminal_state: get_str_opt(m, "terminal_state", ""),
          trace_number: get_str_opt(m, "trace_number", ""),
          line_num,
        }),
      )
    "05" =>
      Ok(
        @record.Addenda::A05({
          payment_related_info: get_str_opt(m, "payment_related_info", ""),
          sequence_number: get_i32_opt(m, "sequence_number", 1),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 1),
          line_num,
        }),
      )
    "10" =>
      Ok(
        @record.Addenda::A10({
          transaction_type_code: get_str_opt(m, "transaction_type_code", ""),
          foreign_payment_amount: get_i64_opt(m, "foreign_payment_amount", 0L),
          foreign_trace_number: get_str_opt(m, "foreign_trace_number", ""),
          receiving_name: get_str_opt(m, "receiving_name", ""),
          reserved: get_str_opt(m, "reserved", "      "),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 1),
          line_num,
        }),
      )
    "11" =>
      Ok(
        @record.Addenda::A11({
          originator_name: get_str_opt(m, "originator_name", ""),
          originator_street_address: get_str_opt(
            m, "originator_street_address", "",
          ),
          reserved: get_str_opt(m, "reserved", @spec.repeat_char(' ', 14)),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 1),
          line_num,
        }),
      )
    "12" =>
      Ok(
        @record.Addenda::A12({
          originator_city_state: get_str_opt(m, "originator_city_state", ""),
          originator_country_postal: get_str_opt(
            m, "originator_country_postal", "",
          ),
          reserved: get_str_opt(m, "reserved", @spec.repeat_char(' ', 14)),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 1),
          line_num,
        }),
      )
    "13" =>
      Ok(
        @record.Addenda::A13({
          odfi_name: get_str_opt(m, "odfi_name", ""),
          odfi_id_qualifier: get_str_opt(m, "odfi_id_qualifier", ""),
          odfi_identification: get_str_opt(m, "odfi_identification", ""),
          odfi_branch_country: get_str_opt(m, "odfi_branch_country", ""),
          reserved: get_str_opt(m, "reserved", @spec.repeat_char(' ', 10)),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 1),
          line_num,
        }),
      )
    "14" =>
      Ok(
        @record.Addenda::A14({
          rdfi_name: get_str_opt(m, "rdfi_name", ""),
          rdfi_id_qualifier: get_str_opt(m, "rdfi_id_qualifier", ""),
          rdfi_identification: get_str_opt(m, "rdfi_identification", ""),
          rdfi_branch_country: get_str_opt(m, "rdfi_branch_country", ""),
          reserved: get_str_opt(m, "reserved", @spec.repeat_char(' ', 10)),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 1),
          line_num,
        }),
      )
    "15" =>
      Ok(
        @record.Addenda::A15({
          receiver_id_number: get_str_opt(m, "receiver_id_number", ""),
          receiver_street_address: get_str_opt(m, "receiver_street_address", ""),
          reserved: get_str_opt(m, "reserved", @spec.repeat_char(' ', 34)),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 1),
          line_num,
        }),
      )
    "16" =>
      Ok(
        @record.Addenda::A16({
          receiver_city_state: get_str_opt(m, "receiver_city_state", ""),
          receiver_country_postal: get_str_opt(m, "receiver_country_postal", ""),
          reserved: get_str_opt(m, "reserved", @spec.repeat_char(' ', 14)),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 1),
          line_num,
        }),
      )
    "17" =>
      Ok(
        @record.Addenda::A17({
          payment_related_info: get_str_opt(m, "payment_related_info", ""),
          sequence_number: get_i32_opt(m, "sequence_number", 1),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 1),
          line_num,
        }),
      )
    "18" =>
      Ok(
        @record.Addenda::A18({
          foreign_correspondent_name: get_str_opt(
            m, "foreign_correspondent_name", "",
          ),
          id_qualifier: get_str_opt(m, "id_qualifier", ""),
          id_number: get_str_opt(m, "id_number", ""),
          branch_country: get_str_opt(m, "branch_country", ""),
          reserved: get_str_opt(m, "reserved", "      "),
          sequence_number: get_i32_opt(m, "sequence_number", 1),
          entry_detail_sequence: get_i32_opt(m, "entry_detail_sequence", 1),
          line_num,
        }),
      )
    "98" =>
      Ok(
        @record.Addenda::A98({
          change_code: get_str_opt(m, "change_code", ""),
          original_trace: get_str_opt(m, "original_trace", ""),
          reserved1: get_str_opt(m, "reserved1", "      "),
          original_dfi: get_str_opt(m, "original_dfi", ""),
          corrected_data: get_str_opt(m, "corrected_data", ""),
          reserved2: get_str_opt(m, "reserved2", @spec.repeat_char(' ', 15)),
          trace_number: get_str_opt(m, "trace_number", ""),
          line_num,
        }),
      )
    "99" =>
      Ok(
        @record.Addenda::A99({
          return_code: get_str_opt(m, "return_code", ""),
          original_trace: get_str_opt(m, "original_trace", ""),
          date_of_death: get_str_opt(m, "date_of_death", "      "),
          original_dfi: get_str_opt(m, "original_dfi", ""),
          addenda_information: get_str_opt(m, "addenda_information", ""),
          trace_number: get_str_opt(m, "trace_number", ""),
          line_num,
        }),
      )
    _ => Err(j_err("unsupported addenda type_code '\{tc}'"))
  }
}

///|
/// Parse a structured JSON representation back into a `@record.AchFile`.
/// When control objects are omitted, BatchControl and FileControl totals are automatically recomputed.
pub fn from_json(input : String) -> Result[@record.AchFile, @record.ParseError] {
  let root_val = @json.parse(input) catch {
    err => return Err(j_err("invalid JSON syntax: \{err}"))
  }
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
  let dest_raw = get_str_opt(fh_m, "immediate_destination", "")
  let orig_raw = get_str_opt(fh_m, "immediate_origin", "")
  let header : @record.FileHeader = {
    priority_code: get_str_opt(fh_m, "priority_code", "01"),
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
    file_creation_date: get_str_opt(fh_m, "file_creation_date", ""),
    file_creation_time: get_str_opt(fh_m, "file_creation_time", "    "),
    file_id_modifier: get_str_opt(fh_m, "file_id_modifier", "A"),
    record_size: get_str_opt(fh_m, "record_size", "094"),
    blocking_factor: get_str_opt(fh_m, "blocking_factor", "10"),
    format_code: get_str_opt(fh_m, "format_code", "1"),
    immediate_destination_name: @spec.pad_right(
      get_str_opt(fh_m, "immediate_destination_name", ""),
      23,
    ),
    immediate_origin_name: @spec.pad_right(
      get_str_opt(fh_m, "immediate_origin_name", ""),
      23,
    ),
    reference_code: @spec.pad_right(get_str_opt(fh_m, "reference_code", ""), 8),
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
    let sec_code = get_str_opt(bm, "sec_code", "PPD")
    let kind = get_str_opt(
      bm,
      "kind",
      if sec_code == "IAT" {
        "iat"
      } else {
        "standard"
      },
    )
    let svc = get_i32_opt(bm, "service_class_code", 200)
    let bnum = get_i32_opt(bm, "batch_number", bi + 1)
    let odfi = get_str_opt(bm, "odfi_identification", "")
    let bh : @record.BatchHeaderKind = if kind == "iat" || sec_code == "IAT" {
      @record.BatchHeaderKind::Iat({
        service_class_code: svc,
        iat_indicator: @spec.pad_right(get_str_opt(bm, "iat_indicator", ""), 16),
        foreign_exchange_indicator: get_str_opt(
          bm, "foreign_exchange_indicator", "FF",
        ),
        foreign_exchange_ref_indicator: get_str_opt(
          bm, "foreign_exchange_ref_indicator", " ",
        ),
        foreign_exchange_reference: @spec.pad_right(
          get_str_opt(bm, "foreign_exchange_reference", ""),
          15,
        ),
        iso_destination_country: get_str_opt(
          bm, "iso_destination_country", "US",
        ),
        originator_identification: @spec.pad_right(
          get_str_opt(bm, "originator_identification", ""),
          10,
        ),
        sec_code: "IAT",
        company_entry_description: @spec.pad_right(
          get_str_opt(bm, "company_entry_description", ""),
          10,
        ),
        iso_originating_currency: get_str_opt(
          bm, "iso_originating_currency", "USD",
        ),
        iso_destination_currency: get_str_opt(
          bm, "iso_destination_currency", "USD",
        ),
        effective_entry_date: get_str_opt(bm, "effective_entry_date", ""),
        settlement_date: @spec.pad_right(
          get_str_opt(bm, "settlement_date", ""),
          3,
        ),
        originator_status_code: get_str_opt(bm, "originator_status_code", "1"),
        odfi_identification: odfi,
        batch_number: bnum,
        line_num,
      })
    } else {
      @record.BatchHeaderKind::Standard({
        service_class_code: svc,
        company_name: @spec.pad_right(get_str_opt(bm, "company_name", ""), 16),
        company_discretionary_data: @spec.pad_right(
          get_str_opt(bm, "company_discretionary_data", ""),
          20,
        ),
        company_identification: @spec.pad_right(
          get_str_opt(bm, "company_identification", ""),
          10,
        ),
        sec_code,
        company_entry_description: @spec.pad_right(
          get_str_opt(bm, "company_entry_description", ""),
          10,
        ),
        company_descriptive_date: @spec.pad_right(
          get_str_opt(bm, "company_descriptive_date", ""),
          6,
        ),
        effective_entry_date: get_str_opt(bm, "effective_entry_date", ""),
        settlement_date: @spec.pad_right(
          get_str_opt(bm, "settlement_date", ""),
          3,
        ),
        originator_status_code: get_str_opt(
          bm,
          "originator_status_code",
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
      let ekind = get_str_opt(
        em,
        "kind",
        if sec_code == "IAT" {
          "iat"
        } else if sec_code == "ADV" {
          "adv"
        } else {
          "standard"
        },
      )
      let default_ind = if addenda.is_empty() { 0 } else { 1 }
      let detail : @record.EntryDetailKind = if ekind == "iat" {
        @record.EntryDetailKind::Iat({
          transaction_code: get_i32_opt(em, "transaction_code", 22),
          rdfi_identification: get_str_opt(em, "rdfi_identification", ""),
          check_digit: get_str_opt(em, "check_digit", ""),
          addenda_records_count: get_i32_opt(
            em,
            "addenda_records_count",
            addenda.length(),
          ),
          reserved1: @spec.pad_right(get_str_opt(em, "reserved1", ""), 13),
          amount: get_i64_opt(em, "amount", 0L),
          dfi_account_number: @spec.pad_right(
            get_str_opt(em, "dfi_account_number", ""),
            35,
          ),
          reserved2: @spec.pad_right(get_str_opt(em, "reserved2", ""), 2),
          ofac_screening_indicator: get_str_opt(
            em, "ofac_screening_indicator", " ",
          ),
          secondary_ofac_indicator: get_str_opt(
            em, "secondary_ofac_indicator", " ",
          ),
          addenda_indicator: get_i32_opt(em, "addenda_indicator", default_ind),
          trace_number: get_str_opt(em, "trace_number", ""),
          line_num: e_line,
        })
      } else if ekind == "adv" {
        @record.EntryDetailKind::Adv({
          transaction_code: get_i32_opt(em, "transaction_code", 81),
          rdfi_identification: get_str_opt(em, "rdfi_identification", ""),
          check_digit: get_str_opt(em, "check_digit", ""),
          dfi_account_number: @spec.pad_right(
            get_str_opt(em, "dfi_account_number", ""),
            15,
          ),
          amount: get_i64_opt(em, "amount", 0L),
          advice_routing_number: get_str_opt(em, "advice_routing_number", ""),
          file_identification: @spec.pad_right(
            get_str_opt(em, "file_identification", ""),
            5,
          ),
          ach_operator_data: get_str_opt(em, "ach_operator_data", " "),
          individual_name: @spec.pad_right(
            get_str_opt(em, "individual_name", ""),
            22,
          ),
          discretionary_data: @spec.pad_right(
            get_str_opt(em, "discretionary_data", ""),
            2,
          ),
          addenda_indicator: get_i32_opt(em, "addenda_indicator", default_ind),
          ach_operator_routing: get_str_opt(em, "ach_operator_routing", ""),
          julian_day: get_str_opt(em, "julian_day", ""),
          sequence_number: get_str_opt(em, "sequence_number", ""),
          line_num: e_line,
        })
      } else {
        @record.EntryDetailKind::Standard({
          transaction_code: get_i32_opt(em, "transaction_code", 22),
          rdfi_identification: get_str_opt(em, "rdfi_identification", ""),
          check_digit: get_str_opt(em, "check_digit", ""),
          dfi_account_number: @spec.pad_right(
            get_str_opt(em, "dfi_account_number", ""),
            17,
          ),
          amount: get_i64_opt(em, "amount", 0L),
          identification_number: @spec.pad_right(
            get_str_opt(em, "identification_number", ""),
            15,
          ),
          individual_name: @spec.pad_right(
            get_str_opt(em, "individual_name", ""),
            22,
          ),
          discretionary_data: @spec.pad_right(
            get_str_opt(em, "discretionary_data", ""),
            2,
          ),
          addenda_indicator: get_i32_opt(em, "addenda_indicator", default_ind),
          trace_number: get_str_opt(em, "trace_number", ""),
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
        let ckind = get_str_opt(
          cm,
          "kind",
          if sec_code == "ADV" {
            "adv"
          } else {
            "standard"
          },
        )
        if ckind == "adv" {
          @record.BatchControlKind::Adv({
            service_class_code: get_i32_opt(cm, "service_class_code", svc),
            entry_addenda_count: get_i32_opt(cm, "entry_addenda_count", 0),
            entry_hash: get_i64_opt(cm, "entry_hash", 0L),
            total_debit: get_i64_opt(cm, "total_debit", 0L),
            total_credit: get_i64_opt(cm, "total_credit", 0L),
            ach_operator_data: @spec.pad_right(
              get_str_opt(cm, "ach_operator_data", ""),
              19,
            ),
            odfi_identification: get_str_opt(cm, "odfi_identification", odfi),
            batch_number: get_i32_opt(cm, "batch_number", bnum),
            line_num,
          })
        } else {
          @record.BatchControlKind::Standard({
            service_class_code: get_i32_opt(cm, "service_class_code", svc),
            entry_addenda_count: get_i32_opt(cm, "entry_addenda_count", 0),
            entry_hash: get_i64_opt(cm, "entry_hash", 0L),
            total_debit: get_i64_opt(cm, "total_debit", 0L),
            total_credit: get_i64_opt(cm, "total_credit", 0L),
            company_identification: @spec.pad_right(
              get_str_opt(cm, "company_identification", ""),
              10,
            ),
            message_auth_code: @spec.pad_right(
              get_str_opt(cm, "message_auth_code", ""),
              19,
            ),
            reserved: @spec.pad_right(get_str_opt(cm, "reserved", ""), 6),
            odfi_identification: get_str_opt(cm, "odfi_identification", odfi),
            batch_number: get_i32_opt(cm, "batch_number", bnum),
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
      let fkind = get_str_opt(fcm, "kind", "standard")
      if fkind == "adv" {
        @record.FileControlKind::Adv({
          batch_count: get_i32_opt(fcm, "batch_count", batches.length()),
          block_count: get_i32_opt(fcm, "block_count", 1),
          entry_addenda_count: get_i32_opt(fcm, "entry_addenda_count", 0),
          entry_hash: get_i64_opt(fcm, "entry_hash", 0L),
          total_debit: get_i64_opt(fcm, "total_debit", 0L),
          total_credit: get_i64_opt(fcm, "total_credit", 0L),
          reserved: @spec.pad_right(get_str_opt(fcm, "reserved", ""), 23),
          line_num,
        })
      } else {
        @record.FileControlKind::Standard({
          batch_count: get_i32_opt(fcm, "batch_count", batches.length()),
          block_count: get_i32_opt(fcm, "block_count", 1),
          entry_addenda_count: get_i32_opt(fcm, "entry_addenda_count", 0),
          entry_hash: get_i64_opt(fcm, "entry_hash", 0L),
          total_debit: get_i64_opt(fcm, "total_debit", 0L),
          total_credit: get_i64_opt(fcm, "total_credit", 0L),
          reserved: @spec.pad_right(get_str_opt(fcm, "reserved", ""), 39),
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
  if needs_recompute {
    Ok(recompute_controls(file))
  } else {
    Ok(file)
  }
}
