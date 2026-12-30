# 1483910393/moonach

Pure MoonBit parser, compliance validator, control calculator, JSON codec, file transformer, and serializer targeting the **2024 NACHA Operating Rules & Guidelines** (94-byte fixed-width ACH electronic payment clearing files).

## Highlights

- **Pure MoonBit core (`spec`, `record`, `codec`, `validate`)**: zero C/FFI dependencies; builds and passes tests across `native`, `js`, `wasm`, and `wasm-gc` on Linux, macOS, and Windows (`moonc >= 1.0.0-rc3`).
- **Complete 2024 NACHA Record & Addenda coverage**: Record Types `1`, `5`, `6`, `7`, `8`, `9` including Standard, **IAT**, and **ADV** layouts plus all 13 Addenda variants (`02`, `05`, `10`–`18`, `98`, `99`) and secondary decoders for Dishonored Return (`R61`–`R70`), Contested Return (`R71`–`R77`), and Refused COR (`C61`–`C69`).
- **All 23 NACHA SEC codes validated**: `ACK`, `ADV`, `ARC`, `ATX`, `BOC`, `CCD`, `CIE`, `COR`, `CTX`, `DNE`, `ENR`, `IAT`, `MTE`, `POP`, `POS`, `PPD`, `RCK`, `SHR`, `TEL`, `TRC`, `TRX`, `WEB`, `XCK`, backed by ANSI X9.100-160 ABA check-digit, US state, ISO 3166-1 alpha-2, and ISO 4217 code tables.
- **Exact `Int64` integer arithmetic**: zero floating-point drift on dollar cents, automatic `Entry Hash` (`sum(RDFI 8-digit) mod 10^10` with wraparound), Batch/File Control recalculation, and 10-line blocking padding (`9`×94).
- **Lossless JSON & file operations**: `to_json` / `from_json` byte-exact round-trip, fluent `FileBuilder` / `BatchBuilder`, and `merge_files` / `flatten_batches` / `split_by_sec`.
- **Differential Oracle in CI**: 110-file corpus (65 valid + 45 invalid) continuously verified against **`github.com/moov-io/ach` v1.72.0** with exact structural & control-field fingerprint matching (`diff -u`).

## Installation

```bash
moon add 1483910393/moonach
```

## Executable Library Examples

All code blocks below are verified directly by `moon test --target all --deny-warn`.

### Build, Validate, Serialize, and Round-Trip an ACH File

```mbt check
///|
test "build, validate, serialize, and re-parse PPD payroll file" {
  let batch = @moonach.BatchBuilder::new(
      service_class_code=220,
      company_name="ACME CORP",
      company_identification="1234567890",
      sec_code="PPD",
      company_entry_description="PAYROLL",
      effective_entry_date="261223",
      odfi_identification="01100001",
    )
    .add_entry(
      transaction_code=22,
      rdfi_routing9="021000021",
      dfi_account_number="12345678901234567",
      amount=350000L,
      identification_number="EMP0001",
      individual_name="JANE DOE",
      addenda05=["DECEMBER PAYROLL BONUS"],
    )
    .add_entry(
      transaction_code=32,
      rdfi_routing9="121042882",
      dfi_account_number="9876543210",
      amount=175050L,
      identification_number="EMP0002",
      individual_name="JOHN SMITH",
    )
    .build()

  let file = @moonach.FileBuilder::new(
      immediate_destination=" 021000021",
      immediate_origin=" 011000015",
      file_creation_date="261222",
      file_creation_time="1430",
      immediate_destination_name="JPMORGAN CHASE",
      immediate_origin_name="FEDERAL RESERVE",
    )
    .add_batch(batch)
    .build()

  assert_eq(@moonach.validate(file).length(), 0)
  assert_eq(file.control.total_credit(), 525050L)
  assert_eq(file.control.entry_hash(), 14204290L)

  let raw = @moonach.serialize(file)
  let reparsed = @moonach.parse(raw).unwrap()
  assert_eq(@moonach.serialize(reparsed), raw)
}
```

### Bidirectional JSON Round-Trip, Merge, Flatten, and Split

```mbt check
///|
test "JSON round-trip, merge_files, flatten_batches, and split_by_sec" {
  let b1 = @moonach.BatchBuilder::new(
      service_class_code=220,
      company_name="ACME CORP",
      company_identification="1234567890",
      sec_code="PPD",
      company_entry_description="PAYROLL",
      effective_entry_date="261223",
      odfi_identification="01100001",
    )
    .add_entry(
      transaction_code=22,
      rdfi_routing9="021000021",
      dfi_account_number="12345678901234567",
      amount=100000L,
      individual_name="JANE DOE",
    )
    .build()
  let f1 = @moonach.FileBuilder::new(
      immediate_destination=" 021000021",
      immediate_origin=" 011000015",
      file_creation_date="261222",
    )
    .add_batch(b1)
    .build()

  let b2 = @moonach.BatchBuilder::new(
      service_class_code=225,
      company_name="ACME B2B",
      company_identification="1234567890",
      sec_code="CCD",
      company_entry_description="COLLECT",
      effective_entry_date="261223",
      odfi_identification="01100001",
    )
    .add_entry(
      transaction_code=27,
      rdfi_routing9="076401251",
      dfi_account_number="5544332211",
      amount=45000L,
      individual_name="SUPPLIER LLC",
    )
    .build()
  let f2 = @moonach.FileBuilder::new(
      immediate_destination=" 021000021",
      immediate_origin=" 011000015",
      file_creation_date="261222",
    )
    .add_batch(b2)
    .build()

  let merged = @moonach.merge_files([f1, f2]).unwrap()
  assert_eq(@moonach.validate(merged).length(), 0)
  let json = @moonach.to_json(merged)
  let restored = @moonach.from_json(json).unwrap()
  assert_eq(@moonach.serialize(restored), @moonach.serialize(merged))

  let split = @moonach.split_by_sec(restored)
  assert_eq(split.length(), 2)
  assert_eq(split[0].0, "PPD")
  assert_eq(split[1].0, "CCD")
}
```

### ABA Routing Check Digit & Return/NOC Lookups

```mbt check
///|
test "ABA routing validation and NACHA Return/NOC lookup" {
  assert_eq(@moonach.aba_check_digit("02100002"), Ok('1'))
  assert_eq(@moonach.is_valid_aba_routing("021000021"), true)
  assert_eq(@moonach.is_valid_aba_routing("021000029"), false)
  assert_eq(
    @moonach.lookup_return_code("R01").unwrap().title,
    "Insufficient Funds",
  )
  assert_eq(
    @moonach.lookup_noc_code("C01").unwrap().title,
    "Incorrect DFI Account Number",
  )
}
```

## CLI Usage

```bash
moon run cmd/main
moon run cmd/main -- validate examples/payroll_ppd.ach
moon run cmd/main -- inspect examples/return_r01.ach
moon run cmd/main -- format examples/bad_hash.ach
moon run cmd/main -- from-json payroll.json
moon run cmd/main -- merge examples/payroll_ppd.ach examples/return_r01.ach
moon run cmd/main -- corpus-check tests/corpus/valid tests/corpus/invalid
moon run cmd/main -- corpus-fingerprint tests/corpus/valid
```

## Benchmarks (`moon bench --release --target wasm-gc`)

Measured on `moonc v1.0.0-rc3` (`bench_test.mbt`, PPD entries with Addenda05):

| Benchmark | Mean ± σ | Range |
| :--- | ---: | ---: |
| `parse_10_entries` | `52.69 µs ± 1.18 µs` | `51.22 µs … 54.42 µs` |
| `parse_100_entries` | `412.00 µs ± 10.73 µs` | `397.91 µs … 429.95 µs` |
| `parse_1000_entries` | `4.11 ms ± 68.00 µs` | `4.02 ms … 4.25 ms` |
| `validate_100_entries` | `43.02 µs ± 711.04 ns` | `42.05 µs … 44.19 µs` |
| `validate_1000_entries` | `433.40 µs ± 6.52 µs` | `425.34 µs … 443.87 µs` |
| `recompute_and_serialize_100` | `163.00 µs ± 3.87 µs` | `158.60 µs … 169.31 µs` |
| `json_roundtrip_100` | `867.89 µs ± 187.75 µs` | `755.09 µs … 1.38 ms` |

## License & Clean-Room Attribution

Licensed under the **Apache License 2.0** (`LICENSE`).
MoonACH is an independent clean-room implementation written from the public **2024 NACHA Operating Rules & Guidelines** and ANSI X9.100-160 routing check-digit specification. [`moov-io/ach`](https://github.com/moov-io/ach) (`v1.72.0`, Apache-2.0) is used strictly as an external black-box differential oracle in CI; no source code is copied or translated into this repository.
