///|
/// Change only the routing field of the first entry, leaving headers and controls intact.
fn entry_routing(raw : String, routing : String) -> @record.AchFile {
  let rows = raw.split("\n").map(fn(row) { row.to_owned() }).to_array()
  rows[2] = @spec.slice_field(rows[2], 0, 3) +
    routing +
    @spec.slice_field(rows[2], 12, 94)
  @codec.parse(rows.join("\n")).unwrap()
}

///|
test "checked writer rejects non-digit RDFI prefixes and check digits in every entry layout" {
  let (adv, _) = adv_trace_fixture()
  for raw in [sample_ppd_ach(), sample_iat_ach(), @codec.serialize(adv)] {
    for
      (routing, col) in [
        ("0210000A1", 4),
        (" 21000021", 4),
        ("02100002X", 12),
        ("02100002 ", 12),
      ] {
      let file = entry_routing(raw, routing)
      match @codec.serialize_checked(@codec.recompute_controls(file)) {
        Err(err) => assert_eq(err.pos, @spec.Pos::new(3, col))
        Ok(_) => fail("checked writer emitted invalid routing '\{routing}'")
      }
    }
  }
}

///|
test "repairing stale controls preserves a numeric routing number with an invalid ABA checksum" {
  let file = entry_routing(sample_ppd_ach(), "021000029")
  let batch = file.batches[0]
  guard batch.control is Standard(bc) else { fail("expected a standard batch") }
  guard file.control is Standard(fc) else { fail("expected a standard file") }
  let stale = {
    ..file,
    batches: [
      {
        ..batch,
        control: Standard({ ..bc, entry_hash: 0L, total_credit: -1L, }),
      },
    ],
    control: Standard({
      ..fc,
      entry_hash: 0L,
      total_credit: 1_000_000_000_000L,
    }),
  }
  let fixed = @codec.recompute_controls(stale)
  let raw = @codec.serialize_checked(fixed).unwrap()
  assert_eq(raw, @codec.serialize(file))
  let detail = @codec.parse(raw).unwrap().batches[0].entries[0].detail
  let routing = detail.rdfi_identification() + detail.check_digit()
  assert_eq(routing, "021000029")
  assert_false(@spec.is_valid_aba_routing(routing))
}
