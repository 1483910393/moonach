///|
/// Bridge for the playground. Keep the original JSON text so that JavaScript
/// never has to round an Int64 before a download or a round trip.
#export_name("analyze")
pub fn analyze(source : String) -> String {
  match @moonach.parse(source) {
    Err(e) => {
      let message = Json::string(e.message).stringify()
      "{\"valid\":false,\"parse_error\":\{message},\"line\":\{e.pos.line},\"col\":\{e.pos.col}}"
    }
    Ok(file) => @moonach.summary_json(file)
  }
}

///|
#export_name("inspectFile")
pub fn inspect_file(source : String) -> String {
  match @moonach.parse(source) {
    Err(_) => ""
    Ok(file) => @moonach.to_json(file)
  }
}

///|
#export_name("recalculate")
pub fn recalculate(source : String) -> String {
  match @moonach.parse(source) {
    Err(_) => ""
    Ok(file) =>
      @moonach.serialize_checked(@moonach.recompute_controls(file)).unwrap_or(
        "",
      )
  }
}
