# MoonACH

Pure MoonBit parser, compliance validator, control calculator, JSON codec, file transformer, and serializer targeting the **2024 NACHA Operating Rules & Guidelines** (94-byte fixed-width ACH electronic payment clearing files).

## Highlights

- **Pure MoonBit core (`spec`, `record`, `codec`, `validate`)**: zero C/FFI dependencies; builds and passes tests across `native`, `js`, `wasm`, and `wasm-gc` in both debug and `--release` modes on Linux, macOS, and Windows (`moonc >= 1.0.0-rc3`).
- **Complete 2024 NACHA Record & Addenda coverage**: Record Types `1`, `5`, `6`, `7`, `8`, `9` including Standard, **IAT**, and **ADV** layouts plus all 13 Addenda variants (`02`, `05`, `10`–`18`, `98`, `99`) and secondary structured decoders for Dishonored Return (`R61`–`R70`), Contested Dishonored Return (`R71`–`R77`), and Refused COR (`C61`–`C69`).
- **All 23 NACHA SEC codes validated**: backed by ANSI X9.100-160 ABA check-digit, US state/territory, ISO 3166-1 alpha-2 country, ISO 4217 currency, IAT transaction type, and POS/SHR card transaction type code tables.
- **Exact `Int64` integer financial arithmetic**: zero floating-point drift on dollar cents, automatic `Entry Hash` (`sum(RDFI 8-digit) mod 10^10` with wraparound), Batch/File Control recalculation, and 10-line blocking padding (`9`×94).
- **Bidirectional JSON & file operations**: lossless `to_json` / `from_json` round-trip, fluent `FileBuilder` / `BatchBuilder`, and `merge_files` / `flatten_batches` / `split_by_sec`.
- **110-file CI Differential Oracle against `moov-io/ach v1.72.0`**: 65 valid + 45 invalid ACH files verified in GitHub Actions with `diff -u` exact structural & control-field fingerprint matching. During differential testing, corpus fixture `14_mte_missing_addenda02.ach` also exposed an upstream nil-pointer `SIGSEGV` panic in `moov-io/ach v1.72.0` (`batchMTE.go:102`), whereas MoonACH safely reports structured diagnostic `ACH055` without panicking.

## Architecture

```text
moonach/
├── spec/       # 94-byte fixed-width primitives, ABA mod-10 checksum, 23 SEC / Return / NOC / US / ISO tables
├── record/     # Typed ADTs for Record Types 1/5/6/7/8/9 (Standard, IAT, ADV, Addenda 02/05/10-18/98/99)
├── codec/      # Parser, serializer, Entry Hash / control recomputation, JSON export/import, merge/flatten/split, builders
├── validate/   # Full 2024 NACHA compliance engine with structured diagnostics (rule code, severity, line/col, field)
├── cmd/main/   # Standalone CLI (validate, inspect, format, from-json, merge, corpus-check, corpus-fingerprint)
├── examples/   # Runnable sample ACH files (payroll_ppd.ach, return_r01.ach, bad_hash.ach)
├── tests/      # Shared 110-file ACH corpus (65 valid + 45 invalid covering all 23 SEC codes & 13 Addenda types)
└── tools/      # Isolated Go black-box differential oracle harness invoking github.com/moov-io/ach@v1.72.0
```

## 2024 NACHA SEC Code Coverage (23 / 23)

| Category | SEC Codes | Key Validated Rules |
| :--- | :--- | :--- |
| Consumer & Corporate | `PPD`, `CCD`, `CTX`, `CIE` | ServiceClass vs TxCode, prenote `$0`, PPD zero-dollar restriction, `Addenda05` limits & CTX 4-digit addenda count |
| Web & Telephone | `WEB`, `TEL` | Single/Recurring `PaymentTypeCode`, TEL `225` debit-only & no `Addenda05`, WEB max 1 `Addenda05` |
| Check Conversion & Truncation | `ARC`, `BOC`, `POP`, `RCK`, `XCK`, `TRC`, `TRX` | Debit-only `225`, Check Serial Number, `$25,000` (`ARC`/`BOC`/`POP`) & `$2,500` (`RCK`/`XCK`) caps, `REDEPCHECK`, TRX addenda count |
| Acknowledgments & Government | `ACK`, `ATX`, `DNE`, `ENR` | `$0` enforcement, `DNE` Federal `OriginatorStatusCode='2'`, `ENR` `AUTOENROLL` + prenote credit codes `23`/`33` |
| Terminal & Card Networks | `MTE`, `POS`, `SHR` | Mandatory `Addenda02`, `MMDD` date, valid US state/territory code, POS/SHR Card Transaction Type |
| Notifications & Returns | `COR` (+ `R01`–`R85` on any SEC) | `COR` `220` + `$0` + `Addenda98`, `C01`–`C13`, Refused COR `C61`–`C69`, Return `R01`–`R53`/`R80`–`R85`, Dishonored `R61`–`R70`, Contested `R71`–`R77` |
| International & Accounting | `IAT`, `ADV` | `IAT` 10–16 strict order, optional 17 (≤2) & 18 (≤5), ISO 3166-1 / ISO 4217, `*`/`\` delimiters, OFAC; `ADV` `280`, `OriginatorStatusCode='0'`, 20-digit totals, Julian Day `001`–`366` |

## Installation

```bash
moon add 1483910393/moonach
```

## Quick Start (Library)

See executable `mbt check` examples in [README.mbt.md](README.mbt.md) (compiled and executed on every `moon test --target all --deny-warn`).

```moonbit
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

let issues = @moonach.validate(file) // 0 issues
let ach_text = @moonach.serialize(file)
let json_text = @moonach.to_json(file)
let restored = @moonach.from_json(json_text).unwrap()
```

## Runnable CLI Examples

```bash
moon update
moon run cmd/main
moon run cmd/main -- validate examples/payroll_ppd.ach
moon run cmd/main -- inspect examples/return_r01.ach
moon run cmd/main -- format examples/bad_hash.ach
moon run cmd/main -- from-json payroll.json
moon run cmd/main -- merge examples/payroll_ppd.ach examples/return_r01.ach
moon run cmd/main -- corpus-check tests/corpus/valid tests/corpus/invalid
moon run cmd/main -- corpus-fingerprint tests/corpus/valid
```

## Verification, Benchmarks & Differential Oracle

```bash
moon check --target all --deny-warn
moon test --target all --deny-warn
moon test --target all --release --deny-warn
moon fmt --check
moon info
moon bench --release --target wasm-gc
```

Measured on `moonc v1.0.0-rc3` (`bench_test.mbt`, PPD entries with `Addenda05`):

| Benchmark | Mean ± σ | Range |
| :--- | ---: | ---: |
| `parse_10_entries` | `52.69 µs ± 1.18 µs` | `51.22 µs … 54.42 µs` |
| `parse_100_entries` | `412.00 µs ± 10.73 µs` | `397.91 µs … 429.95 µs` |
| `parse_1000_entries` | `4.11 ms ± 68.00 µs` | `4.02 ms … 4.25 ms` |
| `validate_100_entries` | `43.02 µs ± 711.04 ns` | `42.05 µs … 44.19 µs` |
| `validate_1000_entries` | `433.40 µs ± 6.52 µs` | `425.34 µs … 443.87 µs` |
| `recompute_and_serialize_100` | `163.00 µs ± 3.87 µs` | `158.60 µs … 169.31 µs` |
| `json_roundtrip_100` | `867.89 µs ± 187.75 µs` | `755.09 µs … 1.38 ms` |

In GitHub Actions CI (`.github/workflows/ci.yml`), `tools/oracle/verify_ach.go` runs `github.com/moov-io/ach@v1.72.0` across all 110 files in `tests/corpus/valid/` (65 files) and `tests/corpus/invalid/` (45 files), then asserts exact `diff -u` parity between `moov-io/ach` and `MoonACH` on `BatchCount`, `BlockCount`, `EntryAddendaCount`, `EntryHash`, `TotalDebit`, `TotalCredit`, and per-batch SEC codes for every valid file.

## License & Attribution

Licensed under the **Apache License 2.0** (`LICENSE`).

MoonACH is an independent clean-room implementation written from the public **2024 NACHA Operating Rules & Guidelines** ACH file format specification and ANSI X9.100-160 ABA routing check-digit rules. [`moov-io/ach`](https://github.com/moov-io/ach) (`v1.72.0`, Apache-2.0) is used strictly as an external black-box differential oracle in CI; no source code is copied or translated into this repository.
