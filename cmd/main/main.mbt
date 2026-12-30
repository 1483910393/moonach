///|
/// Keep file access and output at the command boundary.
priv struct Cli {
  read_text : (String) -> String raise
  read_dir : (String) -> Array[String] raise
  write_line : (String) -> Unit
}

///|
fn Cli::println(cli : Cli, line : String) -> Unit {
  (cli.write_line)(line)
}

///|
fn Cli::usage(cli : Cli) -> Unit {
  cli.println("MoonACH CLI v0.3.0 (2024 NACHA Operating Rules)")
  cli.println("Usage:")
  cli.println("  moon run cmd/main")
  cli.println("  moon run cmd/main -- validate <file.ach>")
  cli.println("  moon run cmd/main -- inspect <file.ach>")
  cli.println("  moon run cmd/main -- format <file.ach>")
  cli.println("  moon run cmd/main -- from-json <file.json>")
  cli.println("  moon run cmd/main -- merge <f1.ach> <f2.ach> ...")
  cli.println("  moon run cmd/main -- corpus-check <valid-dir> <invalid-dir>")
  cli.println("  moon run cmd/main -- corpus-fingerprint <valid-dir>")
}

///|
fn has_errors(issues : Array[@record.ValidationIssue]) -> Bool {
  for iss in issues {
    if iss.severity == @record.Severity::Error {
      return true
    }
  }
  false
}

///|
fn Cli::cmd_validate(cli : Cli, path : String) -> Int32 raise {
  let content = (cli.read_text)(path)
  match @moonach.parse(content) {
    Err(err) => {
      let message = Json::string(err.format_human()).stringify()
      cli.println("{\"valid\": false, \"parse_error\": \{message}}")
      1
    }
    Ok(file) => {
      let issues = @moonach.validate(file)
      cli.println(@moonach.summary_json(file))
      if has_errors(issues) {
        1
      } else {
        0
      }
    }
  }
}

///|
fn Cli::cmd_inspect(cli : Cli, path : String) -> Int32 raise {
  let content = (cli.read_text)(path)
  match @moonach.parse(content) {
    Err(err) => {
      cli.println("parse error: \{err.format_human()}")
      1
    }
    Ok(file) => {
      cli.println(@moonach.to_json(file))
      0
    }
  }
}

///|
fn Cli::print_ach_lines(cli : Cli, out : String) -> Unit {
  for raw in out.split("\n") {
    let line = raw.to_owned()
    if !line.is_empty() {
      cli.println(line)
    }
  }
}

///|
fn Cli::emit_file(cli : Cli, file : @record.AchFile) -> Int32 {
  match @moonach.serialize_checked(file) {
    Err(err) => {
      cli.println("encoding error: \{err.format_human()}")
      1
    }
    Ok(text) => {
      cli.print_ach_lines(text)
      0
    }
  }
}

///|
fn Cli::cmd_format(cli : Cli, path : String) -> Int32 raise {
  let content = (cli.read_text)(path)
  match @moonach.parse(content) {
    Err(err) => {
      cli.println("parse error: \{err.format_human()}")
      1
    }
    Ok(file) => cli.emit_file(@moonach.recompute_controls(file))
  }
}

///|
fn Cli::cmd_from_json(cli : Cli, path : String) -> Int32 raise {
  let content = (cli.read_text)(path)
  match @moonach.from_json(content) {
    Err(err) => {
      cli.println("json error: \{err.format_human()}")
      1
    }
    Ok(file) => {
      let updated = @moonach.recompute_controls(file)
      if has_errors(@moonach.validate(updated)) {
        cli.println(@moonach.summary_json(updated))
        return 1
      }
      cli.emit_file(updated)
    }
  }
}

///|
fn Cli::cmd_merge(cli : Cli, paths : ArrayView[String]) -> Int32 raise {
  if paths.length() < 2 {
    cli.println("merge requires at least two ACH file paths")
    return 2
  }
  let files : Array[@record.AchFile] = []
  for p in paths {
    let content = (cli.read_text)(p)
    match @moonach.parse(content) {
      Err(err) => {
        cli.println("parse error in \{p}: \{err.format_human()}")
        return 1
      }
      Ok(file) => files.push(file)
    }
  }
  match @moonach.merge_files(files) {
    Err(msg) => {
      cli.println("merge error: \{msg}")
      1
    }
    Ok(merged) => cli.emit_file(merged)
  }
}

///|
fn Cli::ach_names(cli : Cli, dir : String) -> Array[String] raise {
  let names = (cli.read_dir)(dir).filter(fn(name) { name.has_suffix(".ach") })
  names.sort_by(fn(a, b) { a.lexical_compare(b) })
  names
}

///|
fn check_valid_sample(name : String, content : String) -> String? {
  let file = match @moonach.parse(content) {
    Err(err) =>
      return Some("FAIL (valid \{name} parse error): \{err.format_human()}")
    Ok(file) => file
  }
  let issues = @moonach.validate(file)
  if has_errors(issues) {
    return Some(
      "FAIL (valid \{name} rejected with \{issues.length()} issue(s)): \{issues[0].code} \{issues[0].message}",
    )
  }
  let canonical = @moonach.serialize(@moonach.recompute_controls(file))
  let reparsed = match @moonach.parse(canonical) {
    Err(err) =>
      return Some(
        "FAIL (valid \{name} round-trip parse error): \{err.format_human()}",
      )
    Ok(file) => file
  }
  if has_errors(@moonach.validate(reparsed)) {
    return Some("FAIL (valid \{name} round-trip validation error)")
  }
  match @moonach.from_json(@moonach.to_json(reparsed)) {
    Err(err) =>
      Some("FAIL (valid \{name} json round-trip error): \{err.format_human()}")
    Ok(restored) if @moonach.serialize(restored) != canonical =>
      Some("FAIL (valid \{name} json round-trip byte mismatch)")
    Ok(_) => None
  }
}

///|
fn Cli::cmd_corpus_check(
  cli : Cli,
  valid_dir : String,
  invalid_dir : String,
) -> Int32 raise {
  let valid_entries = cli.ach_names(valid_dir)
  let invalid_entries = cli.ach_names(invalid_dir)

  let mut valid_passed = 0
  let mut invalid_rejected = 0
  let mut failures = 0

  for name in valid_entries {
    let content = (cli.read_text)("\{valid_dir}/\{name}")
    match check_valid_sample(name, content) {
      None => valid_passed += 1
      Some(message) => {
        cli.println(message)
        failures += 1
      }
    }
  }

  for name in invalid_entries {
    let full = "\{invalid_dir}/\{name}"
    let content = (cli.read_text)(full)
    match @moonach.parse(content) {
      Err(_) => invalid_rejected += 1
      Ok(file) => {
        let issues = @moonach.validate(file)
        if has_errors(issues) {
          invalid_rejected += 1
        } else {
          cli.println("FAIL (invalid \{name} unexpectedly accepted)")
          failures += 1
        }
      }
    }
  }

  cli.println(
    "MoonACH corpus: \{valid_passed} valid passed, \{invalid_rejected} invalid rejected, \{failures} failures",
  )
  if failures > 0 {
    1
  } else {
    0
  }
}

///|
fn Cli::cmd_corpus_fingerprint(cli : Cli, valid_dir : String) -> Int32 raise {
  let valid_entries = cli.ach_names(valid_dir)
  for name in valid_entries {
    let full = "\{valid_dir}/\{name}"
    let content = (cli.read_text)(full)
    match @moonach.parse(content) {
      Err(err) => {
        cli.println("FAIL \{name}: \{err.format_human()}")
        return 1
      }
      Ok(file) => {
        let pairs : Array[(Int32, String)] = []
        for b in file.batches {
          pairs.push((b.header.batch_number(), b.header.sec_code()))
        }
        pairs.sort_by(fn(a, b) { a.0.compare(b.0) })
        let secs : Array[String] = []
        for p in pairs {
          secs.push(p.1)
        }
        let sec_list = secs.join(",")
        let c = file.control
        cli.println(
          "\{name}|batches=\{c.batch_count()}|blocks=\{c.block_count()}|count=\{c.entry_addenda_count()}|hash=\{c.entry_hash()}|debit=\{c.total_debit()}|credit=\{c.total_credit()}|secs=\{sec_list}",
        )
      }
    }
  }
  0
}

///|
fn Cli::execute(cli : Cli, args : ArrayView[String]) -> Int32 raise {
  match args {
    [] => cli.cmd_validate("examples/payroll_ppd.ach")
    ["validate", path] => cli.cmd_validate(path)
    ["inspect", path] => cli.cmd_inspect(path)
    ["format", path] => cli.cmd_format(path)
    ["from-json", path] => cli.cmd_from_json(path)
    ["merge", .. rest] => cli.cmd_merge(rest)
    ["corpus-check", valid_dir, invalid_dir] =>
      cli.cmd_corpus_check(valid_dir, invalid_dir)
    ["corpus-fingerprint", valid_dir] => cli.cmd_corpus_fingerprint(valid_dir)
    ["--help"] | ["-h"] | ["help"] => {
      cli.usage()
      0
    }
    _ => {
      cli.usage()
      2
    }
  }
}

///|
fn Cli::run(cli : Cli, args : ArrayView[String]) -> Int32 {
  cli.execute(args) catch {
    err => {
      cli.println("moonach: \{err}")
      1
    }
  }
}

///|
fn main {
  let cli : Cli = {
    read_text: path => @fs.read_file_to_string(path),
    read_dir: path => @fs.read_dir(path).to_owned(),
    write_line: fn(line) { println(line) },
  }
  let args = @env.args()
  let status = cli.run(args[1:])
  if status != 0 {
    @env.exit(status)
  }
}
