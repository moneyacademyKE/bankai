//// Regression tests for loader honesty (bk-31a4): a file that exists but
//// cannot be read must be an Error, never a silent empty store — the next
//// flush would destroy it. A missing file is still a legitimate empty
//// store (fresh workspace).

import bankai/cli
import bankai/memory
import bankai/message
import bankai/sync/jsonl
import gleam/set
import gleam/string
import gleeunit/should
import simplifile.{Execute, FilePermissions, Read, Write}

const dir = "/tmp/bankai_load_honesty"

/// Nobody may read (0o0) — the owner included.
fn unreadable() -> simplifile.FilePermissions {
  FilePermissions(user: set.new(), group: set.new(), other: set.new())
}

/// Owner read/write, everyone else read (0o644).
fn readable() -> simplifile.FilePermissions {
  FilePermissions(
    user: set.new() |> set.insert(Read) |> set.insert(Write),
    group: set.new() |> set.insert(Read),
    other: set.new() |> set.insert(Read),
  )
}

fn setup() {
  let _ = simplifile.delete(dir)
  let _ = simplifile.create_directory_all(dir)
  Nil
}

/// An unreadable regular file: read fails, is_file is True -> Error.
fn unreadable_path(name: String) -> String {
  let path = dir <> "/" <> name
  let _ = simplifile.write("{}", to: path)
  let _ = simplifile.set_permissions(path, to: unreadable())
  path
}

fn cleanup() {
  // Restore permissions so delete works, then drop the directory.
  let _ = simplifile.set_permissions(dir <> "/tasks.jsonl", to: readable())
  let _ = simplifile.set_permissions(dir <> "/memories.jsonl", to: readable())
  let _ = simplifile.set_permissions(dir <> "/messages.jsonl", to: readable())
  let _ = simplifile.delete(dir)
  Nil
}

pub fn tasks_missing_file_is_empty_test() {
  setup()
  jsonl.load(from: dir <> "/tasks.jsonl")
  |> should.equal(Ok([]))
  cleanup()
}

pub fn tasks_unreadable_file_is_error_test() {
  setup()
  let _ = unreadable_path("tasks.jsonl")
  let assert Error(_) = jsonl.load(from: dir <> "/tasks.jsonl")
  cleanup()
}

pub fn memories_missing_file_is_empty_test() {
  setup()
  memory.load(from: dir <> "/memories.jsonl")
  |> should.equal(Ok([]))
  cleanup()
}

pub fn memories_unreadable_file_is_error_test() {
  setup()
  let _ = unreadable_path("memories.jsonl")
  let assert Error(_) = memory.load(from: dir <> "/memories.jsonl")
  cleanup()
}

pub fn messages_missing_file_is_error_free_empty_test() {
  setup()
  message.load(from: dir <> "/messages.jsonl")
  |> should.equal(Ok([]))
  cleanup()
}

pub fn messages_unreadable_file_is_error_test() {
  setup()
  let _ = unreadable_path("messages.jsonl")
  let assert Error(_) = message.load(from: dir <> "/messages.jsonl")
  cleanup()
}

/// A directory is not a missing file and must never look like an empty store.
pub fn directories_are_not_missing_jsonl_files_test() {
  let ws = "/tmp/bankai_jsonl_directory_read_test"
  let _ = should.be_ok(simplifile.create_directory_all(ws))
  jsonl.load(from: ws) |> should.be_error
  memory.load(from: ws) |> should.be_error
  message.load(from: ws) |> should.be_error
}

/// bk-f250: the file-mode CLI propagates an unreadable tasks.jsonl instead
/// of answering an empty list — the old load_store mask let the next flush
/// destroy the file. The envelope is a String, so assert on the error text.
pub fn cli_list_unreadable_file_is_error_test() {
  setup()
  let _ = unreadable_path("tasks.jsonl")
  let out = cli.run_in(dir, ["list"])
  should.be_true(string.contains(out, "tasks file exists"))
  cleanup()
}

/// A readable store in an unwritable directory must fail at publication,
/// not report success. This keeps the write-error regression independent
/// of the earlier directory-as-file read guard.
pub fn cli_create_unwritable_store_is_error_test() {
  let ws = "/tmp/bankai_unwritable_store_test"
  let _ = simplifile.delete(ws)
  let _ = simplifile.create_directory_all(ws)
  let _ = should.be_ok(simplifile.write("", to: ws <> "/tasks.jsonl"))
  let restricted =
    FilePermissions(
      user: set.new() |> set.insert(Read) |> set.insert(Execute),
      group: set.new(),
      other: set.new(),
    )
  let _ = should.be_ok(simplifile.set_permissions(ws, to: restricted))
  let out = cli.run_in(ws, ["create", "probe"])
  should.be_true(string.contains(out, "could not write"))
  let _ =
    should.be_ok(simplifile.set_permissions(
      ws,
      to: FilePermissions(
        user: set.new()
          |> set.insert(Read)
          |> set.insert(Write)
          |> set.insert(Execute),
        group: set.new(),
        other: set.new(),
      ),
    ))
  let _ = simplifile.delete(ws)
}
