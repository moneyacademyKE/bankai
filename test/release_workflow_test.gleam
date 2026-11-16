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
