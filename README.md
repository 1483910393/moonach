# MoonACH

Pure MoonBit parser, compliance validator, control calculator, and serializer targeting the **2024 NACHA Operating Rules & Guidelines** (94-byte fixed-width ACH electronic payment clearing files).

## Highlights

- **Pure MoonBit core (`spec`, `record`, `codec`, `validate`)**: zero C/FFI dependencies; builds and tests identically on Native, JS, and Wasm (`moon build --target wasm`).
- **Strict 94-byte fixed-width codec**: parses and serializes Record Types `1`, `5`, `6`, `7`, `8`, `9` (including Standard, IAT, and ADV variants plus Addenda `02`, `05`, `10`–`18`, `98`, and `99`) with 10-line blocking padding (`9`×94) and lossless round-trip serialization.
- **Exact integer financial arithmetic**: all dollar amounts use `Int64` cents (zero floating-point drift), automatic `Entry Hash` (`sum(RDFI 8-digit) mod 10^10`), Batch/File Control recalculation, and ABA 9-digit routing number modulo-10 check-digit verification.
- **Compliance validator**: verifies file/batch/entry integrity, Service Class vs. Transaction Code consistency, SEC Code rules, Return (`R01`–`R85`) & Notification of Change (`C01`–`C13`) codes, and reports structured diagnostics with line/column locations.
- **Full-spec target**: aligned with **2024 NACHA Operating Rules & Guidelines** (all 6 record types, all 23 SEC codes, all Addenda types) and differentially cross-checked in CI against **`moov-io/ach` v1.72.0**.

## Installation

```bash
moon add 1483910393/moonach
```

## Runnable Examples

```bash
moon update
moon run cmd/main
moon run cmd/main -- validate examples/payroll_ppd.ach
moon run cmd/main -- inspect examples/return_r01.ach
moon run cmd/main -- corpus-check tests/corpus/valid tests/corpus/invalid
```

## Verification & Differential Oracle

```bash
moon check --deny-warn
moon test --deny-warn
moon fmt --check
moon info
moon build --target wasm
```

In GitHub Actions CI (`.github/workflows/ci.yml`), the shared ACH corpus (`tests/corpus/valid/` and `tests/corpus/invalid/`) is cross-checked by an isolated Go black-box harness (`tools/oracle/verify_ach.go`) calling `github.com/moov-io/ach@v1.72.0`.

## License & Attribution

Licensed under the **Apache License 2.0** (`LICENSE`).

MoonACH is an independent clean-room implementation written from the public **2024 NACHA Operating Rules & Guidelines** ACH file format specification and ANSI X9.100-160 ABA routing check-digit rules. [`moov-io/ach`](https://github.com/moov-io/ach) (`v1.72.0`, Apache-2.0) is used strictly as an external black-box differential oracle in CI; no source code is copied or translated into this repository.
