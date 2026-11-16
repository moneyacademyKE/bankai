import bankai/daemon_store
import bankai/mnesia_store
import gleam/list
import gleam/string
import gleeunit/should

pub fn pages_return_event_strings_and_advance_cursor_test() {
  let ws = "/tmp/bankai_changefeed_page_test"
  let _ = should.be_ok(mnesia_store.init(ws))
  let _ = should.be_ok(mnesia_store.reset_workspace_for_test(ws))
  let _ = should.be_ok(daemon_store.boot(ws))

  let empty = should.be_ok(mnesia_store.change_page(ws, -1, 1))
  empty.floor |> should.equal(-1)
  empty.latest |> should.equal(-1)
  empty.next_after |> should.equal(-1)
  empty.events |> should.equal([])

  let _ = should.be_ok(daemon_store.create(ws, "First", []))
  let _ = should.be_ok(daemon_store.create(ws, "Second", []))
  let first = should.be_ok(mnesia_store.change_page(ws, -1, 1))
  first.floor |> should.equal(0)
  first.latest |> should.equal(1)
  first.next_after |> should.equal(0)
  first.events |> list.length |> should.equal(1)
  string.join(first.events, "")
  |> string.contains("\"offset\":0")
  |> should.be_true
  let second = should.be_ok(mnesia_store.change_page(ws, first.next_after, 1))
  second.next_after |> should.equal(1)
  second.events |> list.length |> should.equal(1)
  string.join(second.events, "")
  |> string.contains("\"offset\":1")
  |> should.be_true
  let after = should.be_ok(mnesia_store.change_page(ws, second.next_after, 1))
  after.next_after |> should.equal(1)
  after.events |> should.equal([])
}

pub fn invalid_page_limits_return_errors_test() {
  let ws = "/tmp/bankai_changefeed_invalid_page_test"
  let _ = should.be_ok(mnesia_store.init(ws))
  mnesia_store.change_page(ws, -1, 0) |> should.be_error
  mnesia_store.change_page(ws, -1, -1) |> should.be_error
}
