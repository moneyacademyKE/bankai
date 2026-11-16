import gleam/list
import gleam/string
import gleeunit/should
import simplifile

pub fn release_backup_names_include_run_and_attempt_test() {
  let workflow =
    should.be_ok(simplifile.read(from: ".github/workflows/publish.yml"))
  let backup_lines =
    workflow
    |> string.split("\n")
    |> list.filter(fn(line) { string.contains(line, "previous/bankai-before-") })
  list.length(backup_lines) |> should.equal(2)
  backup_lines
  |> list.all(fn(line) {
    string.contains(line, "${GITHUB_RUN_ID}-${GITHUB_RUN_ATTEMPT}")
  })
  |> should.be_true
}

pub fn release_requires_published_bytes_to_match_tested_artifact_test() {
  let workflow =
    should.be_ok(simplifile.read(from: ".github/workflows/publish.yml"))
  workflow
  |> string.contains("cmp dist/bankai downloaded/bankai")
  |> should.be_true
}
