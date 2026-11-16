import bankai/daemon_store
import bankai/mnesia_store
import bankai/socket
import bankai/storage/store
import gleam/list
import gleeunit/should

pub fn repeated_labels_are_atomic_and_idempotent_through_daemon_test() {
  let ws = "/tmp/bankai_daemon_multi_label_test"
  let _ = should.be_ok(mnesia_store.init(ws))
  let _ = should.be_ok(mnesia_store.reset_workspace_for_test(ws))
  let _ = should.be_ok(daemon_store.boot(ws))
  let _ = should.be_ok(daemon_store.create(ws, "Multi-label", []))
  let assert [created] =
    should.be_ok(mnesia_store.current_store(ws)) |> store.list
  let args = [created.id, "--label", "a", "--label", "b", "--label", "c"]
  let assert socket.OkResponse(_) =
    socket.handle_request(ws, socket.Request("update", args))
  let updated = should.be_ok(mnesia_store.get_current(ws, created.id))
  list.contains(updated.labels, "a") |> should.be_true
  list.contains(updated.labels, "b") |> should.be_true
  list.contains(updated.labels, "c") |> should.be_true
  let versions = should.be_ok(mnesia_store.version_store(ws)) |> store.list
  list.length(versions) |> should.equal(2)
  let assert socket.OkResponse(_) =
    socket.handle_request(ws, socket.Request("update", args))
  let repeated = should.be_ok(mnesia_store.version_store(ws)) |> store.list
  list.length(repeated) |> should.equal(2)
}
