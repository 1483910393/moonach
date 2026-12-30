# 1483910393/moonach

**v0.3.0** · [Playground](https://1483910393.github.io/moonach/) · [中文快速上手](https://github.com/1483910393/moonach/blob/main/README.zh-CN.md) · [Mooncakes](https://mooncakes.io/docs/1483910393/moonach) · [GitHub](https://github.com/1483910393/moonach) · [CI](https://github.com/1483910393/moonach/actions/workflows/ci.yml)

MoonACH provides a MoonBit library, CLI and browser playground for reading, validating and writing 94-byte ACH payment records. It handles standard, IAT and ADV layouts, 23 Standard Entry Class (SEC) codes and 13 addenda types (`02`, `05`, `10`–`18`, `98`, `99`). Use it to inspect a file, recalculate controls, convert between ACH and JSON, or merge and split batches.

The checks target selected rules from the **2024 NACHA Operating Rules & Guidelines**. A passing result means the implemented checks found no errors. It does not certify compliance or guarantee bank acceptance.

## Try the browser playground

Open the [Playground](https://1483910393.github.io/moonach/) and select **Payroll**. The bilingual playground runs the same MoonBit library as the CLI, compiled to JavaScript. Files stay in your browser. **Use only the built-in examples or de-identified samples.** The demo accepts ASCII ACH files up to 256 KiB.

1. Select line 3 and click **Amount** to highlight columns 30–39.
2. Choose **Edit source**, change `0000350000` to `0000350001` on that line and click **Validate**. Click `ACH027` or `ACH013` to locate the stale batch or file total.
3. Click **Recalculate controls**. Validation should pass with total credits of **$5,250.51**. Use **Save** in **Records** or **JSON** to download the corresponding file.
4. Switch to **Errors** and recalculate. `ACH032` remains because a routing check digit is wrong.

The other samples cover returns, IAT and ADV. At build time, the playground derives 23 record layouts from the MoonBit field declarations and checks that each spans 94 bytes.

## Try the CLI from source

Use MoonBit with `moonc` 1.0.0-rc3 or newer. The CLI examples use the toolchain default (`wasm` on the tested version). On Windows, native builds and `--target all` tests require an [MSVC-compatible toolchain](https://docs.moonbitlang.com/en/stable/toolchain/moon/package.html) with C++ tools and the Windows SDK (`cl.exe` or `clang-cl.exe`).

```bash
git clone https://github.com/1483910393/moonach.git
cd moonach
moon version --all
moon update
moon run cmd/main -- validate examples/payroll_ppd.ach
```

The sample has one batch, two entries and one addendum. Check the JSON output for `"valid": true`, `"error_count": 0` and `"total_credit_cents": 525050`. Running `moon run cmd/main` without arguments validates the same file.

## Run the playground locally

From the cloned repository root, with `moon`, Node.js and Python 3 on your path, run the following commands and open [127.0.0.1:8080](http://127.0.0.1:8080/).

```bash
node tools/build_web.mjs
python -m http.server 8080 --bind 127.0.0.1 --directory _build/playground
```

Use `python3` if that is the name of your Python 3 executable. To run the browser tests after building, install `playwright==1.66.1` in a Python virtual environment, run `python -m playwright install chromium`, then run `python tests/playground_test.py -v`. The tests start their own local server.

## Install the library

Run these commands in an existing MoonBit module.

```bash
moon update
moon add 1483910393/moonach
```

Add the package to the `import` block of the calling package's `moon.pkg`. This makes the library available as `@moonach`. If only black-box tests import the library, end the import block with `} for "test"`.

```text
import {
  "1483910393/moonach",
}
```

### Amounts and validation

- Supply amounts as non-negative integer cents. For example, `350000L` means $3,500.00. Amounts and totals must fit their fixed-width fields and stay within 0 to 9,223,372,036,854,775,807 (`Int64` maximum). The parser rejects ADV control totals above that limit even though the field has 20 digits.
- Use `@moonach.validate(file)` for business rules, routing checks and control totals. Call `@moonach.serialize_checked(file)` to check monetary ranges, transaction codes, routing field widths and digits and printable 94-byte output records before writing. It returns the encoded string or a `ParseError`. The examples unwrap known inputs. Handle `Err` when processing external data.
- JSON accepts unsigned integer tokens and strings of decimal digits. Duplicate keys, fractions, exponents and overlong fields are rejected. Omit entire control objects to request recalculation, or include both debit and credit totals in each supplied control. The CLI validates the recalculated file before writing it.
- Two-digit years are interpreted as 2000–2099. Batch consolidation compares all header attributes except the record location and batch number. If a trace sequence has no free numbers, the group keeps its original batches.

## Executable Library Examples

`moon test --target all --deny-warn` runs the three `mbt check` examples below.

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

  let raw = @moonach.serialize_checked(file).unwrap()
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

  let flattened = @moonach.flatten_batches(restored)
  assert_eq(flattened.batches.length(), 2)
  let split = @moonach.split_by_sec(flattened)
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

## CLI examples

Run these from the repository root after the first validation above. To round-trip the sample, write the detailed JSON from `inspect` to disk, recreate the ACH file with `from-json`, then validate the result. Use a shell with UTF-8 output redirection, such as Bash or PowerShell 7.

```bash
moon run cmd/main -- inspect examples/payroll_ppd.ach > _build/payroll.json
moon run cmd/main -- from-json _build/payroll.json > _build/roundtrip.ach
moon run cmd/main -- validate _build/roundtrip.ach
```

The result should have the same entry count and credit total as the original. `from-json` recalculates controls when writing the ACH file.

```bash
moon run cmd/main -- inspect examples/return_r01.ach
moon run cmd/main -- merge examples/payroll_ppd.ach examples/return_r01.ach
moon run cmd/main -- format examples/bad_hash.ach > _build/recomputed.ach
```

`format` recalculates batch and file controls and regenerates block padding. It leaves the entry data intact. In this negative example the routing number `021000029` still has an invalid check digit. The following validation should report `ACH032` and exit with status 1.

```bash
moon run cmd/main -- validate _build/recomputed.ach
```

## Verification

The [CI workflow](https://github.com/1483910393/moonach/blob/main/.github/workflows/ci.yml) runs debug and release tests on Linux, macOS and Windows, checks browser interactions and requires at least 90% MoonBit coverage. The validator separates file, batch, entry, SEC, addenda and IAT rules. Regression tests check error locations, amount limits, malformed JSON, duplicate traces and IAT ordering.

Run these checks from the repository root with the toolchains for `native`, `js`, `wasm` and `wasm-gc` installed.

```bash
moon check --target all --deny-warn
moon build --target all --deny-warn
moon test --target all --deny-warn
moon test --target all --release --deny-warn
moon fmt --check
moon info
moon run cmd/main -- corpus-check tests/corpus/valid tests/corpus/invalid
moon run cmd/main -- corpus-fingerprint tests/corpus/valid
moon coverage analyze -- -f full_summary
```

Run `python3 tests/cli_test.py -v` after building the debug `wasm-gc` CLI to check exit codes and redirected output. The corpus contains **65 valid and 45 invalid files**. For each valid file, `corpus-check` recalculates controls, revalidates the serialized file and checks that its JSON round-trip preserves the resulting ACH bytes. It also checks that MoonACH rejects each invalid file.

CI runs [a separate Go harness](https://github.com/1483910393/moonach/blob/main/tools/oracle/verify_ach.go) using Go 1.26 and `moov-io/ach` v1.72.0. For the 65 valid files, `diff -u` compares the batch count, block count, entry/addenda count, entry hash, debit and credit totals, and SEC codes in batch-number order. For the 45 invalid files, CI checks rejection only. The harness reports a recovered upstream panic as a rejection. Error messages and individual transaction fields are outside this comparison.

## Benchmarks (`moon bench --release --target wasm-gc`)

Reference measurements from v0.2.1 on Windows x64 (Intel Core i7-13650HX, `moonc v1.0.0-rc3+59b6157b9`) with `bench_test.mbt` and PPD entries with Addenda05. Timings depend on hardware and system load.

| Benchmark | Mean ± σ | Range |
| :--- | ---: | ---: |
| `parse_10_entries` | 57.73 µs ± 4.77 µs | 51.21–64.71 µs |
| `parse_100_entries` | 491.32 µs ± 48.29 µs | 427.84–561.02 µs |
| `parse_1000_entries` | 5.13 ms ± 842.69 µs | 4.38–6.83 ms |
| `validate_100_entries` | 48.67 µs ± 1.36 µs | 46.60–50.87 µs |
| `validate_1000_entries` | 655.38 µs ± 93.19 µs | 560.57–834.80 µs |
| `recompute_and_serialize_100` | 254.54 µs ± 29.11 µs | 203.47–294.24 µs |
| `json_roundtrip_100` | 1.04 ms ± 215.63 µs | 830.69 µs–1.40 ms |

## License & Attribution

MoonACH is licensed under the [Apache License 2.0](https://github.com/1483910393/moonach/blob/main/LICENSE). It independently implements ACH record layouts and ABA routing check-digit rules. No source code from the reference implementation was copied or translated. The CI harness uses [moov-io/ach v1.72.0](https://github.com/moov-io/ach/tree/v1.72.0) (Apache-2.0) as an external reference. The MoonBit library and CLI do not depend on Go.
