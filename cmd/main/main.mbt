///|
fn usage() -> Unit {
  println("MoonACH CLI v0.2.0 (2024 NACHA Operating Rules)")
  println("Usage:")
  println("  moon run cmd/main")
  println("  moon run cmd/main -- validate <file.ach>")
  println("  moon run cmd/main -- inspect <file.ach>")
  println("  moon run cmd/main -- format <file.ach>")
  println("  moon run cmd/main -- from-json <file.json>")
  println("  moon run cmd/main -- merge <f1.ach> <f2.ach> ...")
  println("  moon run cmd/main -- corpus-check <valid-dir> <invalid-dir>")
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
fn cmd_validate(path : String) -> Int32 raise {
  let content = @fs.read_file_to_string(path)
  match @moonach.parse(content) {
    Err(err) => {
      println("{\"valid\": false, \"parse_error\": \"\{err.format_human()}\"}")
      1
    }
    Ok(file) => {
      let issues = @moonach.validate(file)
      println(@moonach.summary_json(file))
      if has_errors(issues) {
        1
      } else {
        0
      }
    }
  }
}

///|
fn cmd_inspect(path : String) -> Int32 raise {
  let content = @fs.read_file_to_string(path)
  match @moonach.parse(content) {
    Err(err) => {
      println("parse error: \{err.format_human()}")
      1
    }
    Ok(file) => {
      println(@moonach.to_json(file))
      0
    }
  }
}

///|
fn print_ach_lines(out : String) -> Unit {
  for raw in out.split("\n") {
    let line = raw.to_owned()
    if !line.is_empty() {
      println(line)
    }
  }
}

///|
fn cmd_format(path : String) -> Int32 raise {
  let content = @fs.read_file_to_string(path)
  match @moonach.parse(content) {
    Err(err) => {
      println("parse error: \{err.format_human()}")
      1
    }
    Ok(file) => {
      let fixed = @moonach.recompute_controls(file)
      print_ach_lines(@moonach.serialize(fixed))
      0
    }
  }
}

///|
fn cmd_from_json(path : String) -> Int32 raise {
  let content = @fs.read_file_to_string(path)
  match @moonach.from_json(content) {
    Err(err) => {
      println("json error: \{err.format_human()}")
      1
    }
    Ok(file) => {
      print_ach_lines(@moonach.serialize(@moonach.recompute_controls(file)))
      0
    }
  }
}

///|
fn cmd_merge(paths : ArrayView[String]) -> Int32 raise {
  if paths.length() < 2 {
    println("merge requires at least two ACH file paths")
    return 2
  }
  let files : Array[@record.AchFile] = []
  for p in paths {
    let content = @fs.read_file_to_string(p)
    match @moonach.parse(content) {
      Err(err) => {
        println("parse error in \{p}: \{err.format_human()}")
        return 1
      }
      Ok(file) => files.push(file)
    }
  }
  match @moonach.merge_files(files) {
    Err(msg) => {
      println("merge error: \{msg}")
      1
    }
    Ok(merged) => {
      print_ach_lines(@moonach.serialize(merged))
      0
    }
  }
}

///|
fn cmd_corpus_check(valid_dir : String, invalid_dir : String) -> Int32 raise {
  let valid_entries = @fs.read_dir(valid_dir).to_owned()
  valid_entries.sort()
  let invalid_entries = @fs.read_dir(invalid_dir).to_owned()
  invalid_entries.sort()

  let mut valid_passed = 0
  let mut invalid_rejected = 0
  let mut failures = 0

  for name in valid_entries {
    if !name.has_suffix(".ach") {
      continue
    }
    let full = "\{valid_dir}/\{name}"
    let content = @fs.read_file_to_string(full)
    match @moonach.parse(content) {
      Err(err) => {
        println("FAIL (valid \{name} parse error): \{err.format_human()}")
        failures += 1
      }
      Ok(file) => {
        let issues = @moonach.validate(file)
        if has_errors(issues) {
          println(
            "FAIL (valid \{name} rejected with \{issues.length()} issue(s)): \{issues[0].code} \{issues[0].message}",
          )
          failures += 1
        } else {
          let reserialized = @moonach.serialize(
            @moonach.recompute_controls(file),
          )
          match @moonach.parse(reserialized) {
            Err(err) => {
              println(
                "FAIL (valid \{name} round-trip parse error): \{err.format_human()}",
              )
              failures += 1
            }
            Ok(file2) =>
              if has_errors(@moonach.validate(file2)) {
                println("FAIL (valid \{name} round-trip validation error)")
                failures += 1
              } else {
                valid_passed += 1
              }
          }
        }
      }
    }
  }

  for name in invalid_entries {
    if !name.has_suffix(".ach") {
      continue
    }
    let full = "\{invalid_dir}/\{name}"
    let content = @fs.read_file_to_string(full)
    match @moonach.parse(content) {
      Err(_) => invalid_rejected += 1
      Ok(file) => {
        let issues = @moonach.validate(file)
        if has_errors(issues) {
          invalid_rejected += 1
        } else {
          println("FAIL (invalid \{name} unexpectedly accepted)")
          failures += 1
        }
      }
    }
  }

  println(
    "MoonACH corpus: \{valid_passed} valid passed, \{invalid_rejected} invalid rejected, \{failures} failures",
  )
  if failures > 0 {
    1
  } else {
    0
  }
}

///|
fn execute(args : ArrayView[String]) -> Int32 raise {
  match args {
    [] => cmd_validate("examples/payroll_ppd.ach")
    ["validate", path] => cmd_validate(path)
    ["inspect", path] => cmd_inspect(path)
    ["format", path] => cmd_format(path)
    ["from-json", path] => cmd_from_json(path)
    ["merge", .. rest] => cmd_merge(rest)
    ["corpus-check", valid_dir, invalid_dir] =>
      cmd_corpus_check(valid_dir, invalid_dir)
    ["--help"] | ["-h"] | ["help"] => {
      usage()
      0
    }
    _ => {
      usage()
      2
    }
  }
}

///|
fn main {
  let args = @env.args()
  let status = execute(args[1:]) catch {
    err => {
      println("moonach: \{err}")
      1
    }
  }
  if status != 0 {
    @env.exit(status)
  }
}
