//// Processes for the Gleam native target: the canonical implementation of
//// the process, subject, and selector API. The `gleam/erlang/process`
//// module of the native `gleam_erlang` compatibility package is a thin
//// wrapper over this module, so code written against either works on this
//// target.
////
//// The API mirrors `gleam_erlang`'s process module so that programs and
//// libraries written for the BEAM work unchanged.

import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string

/// A `Pid` (or Process identifier) is a reference to a process. Each
/// process has a `Pid` and it is one of the lowest level building blocks
/// of inter-process communication.
///
pub type Pid

/// A raw runtime subject handle: the channel messages travel over.
type RawSubject

/// A message value whose type has been erased; selectors carry these to
/// their handler functions, which restore the type the sending subject
/// guaranteed.
type RawMessage

@external(native, "runtime", "gleam_native_identity")
fn coerce(value: a) -> b

@external(native, "runtime", "gleam_native_process_self")
fn raw_self() -> Int

@external(native, "runtime", "gleam_native_process_spawn")
fn raw_spawn(body: fn() -> anything, link: Bool) -> Int

@external(native, "runtime", "gleam_native_process_subject_new")
fn raw_subject_new() -> RawSubject

@external(native, "runtime", "gleam_native_process_send")
fn raw_send(subject: RawSubject, message: message) -> Nil

@external(native, "runtime", "gleam_native_process_subject_owner")
fn raw_subject_owner(subject: RawSubject) -> Int

@external(native, "runtime", "gleam_native_process_subject_tag")
fn raw_subject_tag(subject: RawSubject) -> Int

@external(native, "runtime", "gleam_native_process_receive_any")
fn raw_receive_any(
  tags: List(Int),
  timeout_ms: Int,
  catch_all: Bool,
) -> Result(#(Int, RawMessage), Nil)

@external(native, "runtime", "gleam_native_process_sleep")
fn raw_sleep(milliseconds: Int) -> Nil

@external(native, "runtime", "gleam_native_process_is_alive")
fn raw_is_alive(pid: Int) -> Bool

@external(native, "runtime", "gleam_native_process_monitor")
fn raw_monitor(pid: Int) -> Int

@external(native, "runtime", "gleam_native_process_demonitor")
fn raw_demonitor(pid: Int, tag: Int) -> Nil

@external(native, "runtime", "gleam_native_process_link")
fn raw_link(pid: Int) -> Bool

@external(native, "runtime", "gleam_native_process_unlink")
fn raw_unlink(pid: Int) -> Nil

@external(native, "runtime", "gleam_native_process_trap_exits")
fn raw_trap_exits(flag: Bool) -> Nil

@external(native, "runtime", "gleam_native_process_exit_tag")
fn raw_exit_tag() -> Int

@external(native, "runtime", "gleam_native_process_exit_signal")
fn raw_exit_signal(pid: Int, reason: String) -> Nil

@external(native, "runtime", "gleam_native_process_kill")
fn raw_kill(pid: Int) -> Nil

@external(native, "runtime", "gleam_native_process_fresh_tag")
fn raw_fresh_tag() -> Int

@external(native, "runtime", "gleam_native_process_register")
fn raw_register(pid: Int, name: Int) -> Bool

@external(native, "runtime", "gleam_native_process_unregister")
fn raw_unregister(name: Int) -> Bool

@external(native, "runtime", "gleam_native_process_named")
fn raw_named(name: Int) -> Int

@external(native, "runtime", "gleam_native_process_send_named")
fn raw_send_named(name: Int, message: message) -> Bool

@external(native, "runtime", "gleam_native_process_send_tagged")
fn raw_send_tagged(pid: Int, tag: Int, message: message) -> Bool

@external(native, "runtime", "gleam_native_process_flush")
fn raw_flush() -> Nil

@external(native, "runtime", "gleam_native_process_send_after")
fn raw_send_after(subject: RawSubject, delay_ms: Int, message: message) -> Int

@external(native, "runtime", "gleam_native_process_send_after_named")
fn raw_send_after_named(name: Int, delay_ms: Int, message: message) -> Int

@external(native, "runtime", "gleam_native_process_cancel_timer")
fn raw_cancel_timer(id: Int) -> Int

/// Milliseconds of monotonic time since the program started. Native-target
/// extra, used to measure restart-intensity windows.
///
@external(native, "runtime", "gleam_native_process_monotonic_ms")
pub fn monotonic_ms() -> Int

/// Terminate the current process abnormally with the given reason, as
/// `erlang:exit/1` would. Native-target extra.
///
@external(native, "runtime", "gleam_native_process_exit_self")
pub fn exit_self(reason: String) -> anything

/// Get the `Pid` for the current process.
///
pub fn self() -> Pid {
  coerce(raw_self())
}

/// Create a new process that runs concurrently to the creator, linked to
/// the creator process. When a process terminates an exit signal is sent
/// to all linked processes, causing them to either terminate or have to
/// handle the signal. If you want an unlinked process use the
/// `spawn_unlinked` function.
///
pub fn spawn(running: fn() -> anything) -> Pid {
  coerce(raw_spawn(running, True))
}

/// Create a new unlinked process that runs concurrently to the creator.
///
pub fn spawn_unlinked(running: fn() -> anything) -> Pid {
  coerce(raw_spawn(running, False))
}

/// A `Subject` is a value that processes can use to send and receive
/// messages to and from each other in a well typed way.
///
/// Each subject is "owned" by the process that created it. Any process can
/// use the `send` function to send a message of the correct type to the
/// process that owns the subject, and the owner can use the `receive`
/// function or the `Selector` type to receive these messages.
///
pub opaque type Subject(message) {
  Subject(raw: RawSubject)
  NamedSubject(name: Name(message))
}

/// A name is an identity that a process can adopt, after which they will
/// receive messages sent to that name. Names are globally unique as each
/// process can have at most 1 name, and each name can be registered by at
/// most 1 process. Create all the names your program needs at the start of
/// your program and pass them down.
///
pub opaque type Name(message) {
  Name(tag: Int, prefix: String)
}

/// Generate a new name that a process can register itself with using the
/// `register` function, and other processes can send messages to using
/// `named_subject`.
///
pub fn new_name(prefix prefix: String) -> Name(message) {
  Name(tag: raw_fresh_tag(), prefix: prefix)
}

/// Create a subject for a name, which can be used to send and receive
/// messages. All subjects created for the same name behave identically
/// and can be used interchangably.
///
pub fn named_subject(name: Name(message)) -> Subject(message) {
  NamedSubject(name)
}

/// Get the name of a subject, returning an error if it doesn't have one.
///
pub fn subject_name(subject: Subject(message)) -> Result(Name(message), Nil) {
  case subject {
    NamedSubject(name:) -> Ok(name)
    Subject(..) -> Error(Nil)
  }
}

/// Create a new `Subject` owned by the current process.
///
pub fn new_subject() -> Subject(message) {
  Subject(raw: raw_subject_new())
}

/// Get the owner process for a subject, which is the process that will
/// receive any messages sent using the subject.
///
/// If the subject was created from a name and no process is currently
/// registered with that name then this function will return an error.
///
pub fn subject_owner(subject: Subject(message)) -> Result(Pid, Nil) {
  case subject {
    NamedSubject(name) -> named(name)
    Subject(raw) -> Ok(coerce(raw_subject_owner(raw)))
  }
}

/// The tag a subject's messages are delivered under, used to key selector
/// handlers.
fn subject_tag(subject: Subject(message)) -> Int {
  case subject {
    NamedSubject(Name(tag:, ..)) -> tag
    Subject(raw) -> raw_subject_tag(raw)
  }
}

/// Send a message to a process using a `Subject`. The message must be of
/// the type that the `Subject` accepts.
///
/// This function does not wait for the receiver to call the `receive`
/// function, instead it returns once the message has been placed in the
/// process' mailbox.
///
/// # Panics
///
/// This function will panic when sending to a named subject if no process
/// is currently registered under that name.
///
pub fn send(subject: Subject(message), message: message) -> Nil {
  case subject {
    Subject(raw) -> raw_send(raw, message)
    NamedSubject(Name(tag:, ..)) -> {
      let assert True = raw_send_named(tag, message)
        as "Sending to unregistered name"
      Nil
    }
  }
}

/// Receive a message that has been sent to current process using the
/// `Subject`.
///
/// If there is not an existing message for the `Subject` in the process'
/// mailbox or one does not arrive `within` the permitted timeout then the
/// `Error(Nil)` is returned.
///
/// ## Panics
///
/// This function will panic if a process tries to receive with a non-named
/// subject that it does not own.
///
pub fn receive(
  from subject: Subject(message),
  within timeout: Int,
) -> Result(message, Nil) {
  assert_owner(subject)
  case raw_receive_any([subject_tag(subject)], timeout, False) {
    Ok(#(_, message)) -> Ok(coerce(message))
    Error(Nil) -> Error(Nil)
  }
}

/// Receive a message that has been sent to current process using the
/// `Subject`, waiting for as long as it takes.
///
pub fn receive_forever(from subject: Subject(message)) -> message {
  assert_owner(subject)
  let assert Ok(#(_, message)) =
    raw_receive_any([subject_tag(subject)], -1, False)
  coerce(message)
}

fn assert_owner(subject: Subject(message)) -> Nil {
  case subject {
    NamedSubject(..) -> Nil
    Subject(raw) ->
      case raw_subject_owner(raw) == raw_self() {
        True -> Nil
        False ->
          panic as "Cannot receive with a subject owned by another process"
      }
  }
}

/// A type that enables a process to wait for messages from multiple
/// `Subject`s at the same time, returning whichever message arrives first.
///
pub opaque type Selector(payload) {
  Selector(
    handlers: List(#(Int, fn(RawMessage) -> payload)),
    catch_all: Option(fn(RawMessage) -> payload),
  )
}

/// Create a new `Selector` which can be used to receive messages on
/// multiple `Subject`s at once.
///
pub fn new_selector() -> Selector(payload) {
  Selector(handlers: [], catch_all: None)
}

/// Receive a message that has been sent to current process using any of
/// the `Subject`s that have been added to the `Selector` with the
/// `select*` functions, within the timeout.
///
pub fn selector_receive(
  from from: Selector(payload),
  within within: Int,
) -> Result(payload, Nil) {
  let tags = list.map(from.handlers, fn(handler) { handler.0 })
  let catch_all = option.is_some(from.catch_all)
  case raw_receive_any(tags, within, catch_all) {
    Ok(#(tag, message)) -> Ok(apply_handler(from, tag, message))
    Error(Nil) -> Error(Nil)
  }
}

/// Similar to `selector_receive` but waits forever for a message to
/// arrive rather than timing out.
///
pub fn selector_receive_forever(from from: Selector(payload)) -> payload {
  let tags = list.map(from.handlers, fn(handler) { handler.0 })
  let catch_all = option.is_some(from.catch_all)
  let assert Ok(#(tag, message)) = raw_receive_any(tags, -1, catch_all)
  apply_handler(from, tag, message)
}

fn apply_handler(
  selector: Selector(payload),
  tag: Int,
  message: RawMessage,
) -> payload {
  let found =
    list.find(selector.handlers, fn(handler) { handler.0 == tag })
  case found, selector.catch_all {
    Ok(#(_, handler)), _ -> handler(message)
    Error(Nil), Some(handler) -> handler(message)
    Error(Nil), None ->
      panic as "Selector received a message it has no handler for"
  }
}

/// Add a transformation function to a selector. When a message is received
/// using this selector the transformation function is applied to the
/// message.
///
pub fn map_selector(selector: Selector(a), mapping: fn(a) -> b) -> Selector(b) {
  Selector(
    handlers: list.map(selector.handlers, fn(handler) {
      #(handler.0, fn(message) { mapping(handler.1(message)) })
    }),
    catch_all: option.map(selector.catch_all, fn(handler) {
      fn(message) { mapping(handler(message)) }
    }),
  )
}

/// Merge one selector into another, producing a selector that contains the
/// message handlers of both.
///
/// If a subject is handled by both selectors the handler function of the
/// second selector is used.
///
pub fn merge_selector(a: Selector(a), b: Selector(a)) -> Selector(a) {
  Selector(
    handlers: list.append(b.handlers, a.handlers),
    catch_all: option.or(b.catch_all, a.catch_all),
  )
}

pub type ExitMessage {
  ExitMessage(pid: Pid, reason: ExitReason)
}

pub type ExitReason {
  Normal
  Killed
  Abnormal(reason: Dynamic)
}

fn cast_exit_reason(reason: String) -> ExitReason {
  case reason {
    "normal" -> Normal
    "killed" -> Killed
    other -> Abnormal(dynamic.string(other))
  }
}

/// Add a handler for trapped exit messages. In order for these messages to
/// be sent to the process when a linked process exits the process must
/// call the `trap_exit` beforehand.
///
pub fn select_trapped_exits(
  selector: Selector(a),
  handler: fn(ExitMessage) -> a,
) -> Selector(a) {
  let handler = fn(message: RawMessage) -> a {
    let #(pid, reason) = coerce(message)
    handler(ExitMessage(coerce(pid), cast_exit_reason(reason)))
  }
  Selector(..selector, handlers: [#(raw_exit_tag(), handler), ..selector.handlers])
}

/// Discard all messages in the current process' mailbox.
///
/// Warning: This function may cause other processes to crash if they sent
/// a message to the current process and are waiting for a response, so
/// use with caution. This function may be useful in tests.
///
pub fn flush_messages() -> Nil {
  raw_flush()
}

/// Add a new `Subject` to the `Selector` so that its messages can be
/// selected from the receiver process inbox.
///
pub fn select(
  selector: Selector(payload),
  for subject: Subject(payload),
) -> Selector(payload) {
  select_map(selector, subject, fn(x) { x })
}

/// Add a new `Subject` to the `Selector` so that its messages can be
/// selected from the receiver process inbox, transformed by the mapping
/// function.
///
pub fn select_map(
  selector: Selector(payload),
  for subject: Subject(message),
  mapping transform: fn(message) -> payload,
) -> Selector(payload) {
  let handler = fn(message: RawMessage) { transform(coerce(message)) }
  Selector(..selector, handlers: [
    #(subject_tag(subject), handler),
    ..selector.handlers
  ])
}

/// Remove a `Subject` from the `Selector` so that its messages will not be
/// selected from the receiver process inbox.
///
pub fn deselect(
  selector: Selector(payload),
  for subject: Subject(message),
) -> Selector(payload) {
  let tag = subject_tag(subject)
  Selector(
    ..selector,
    handlers: list.filter(selector.handlers, fn(handler) { handler.0 != tag }),
  )
}

/// Add a handler to a selector for tuple messages with a given tag in the
/// first position followed by a given number of fields.
///
/// This exists for compatibility with the BEAM target, where messages sent
/// from other BEAM languages arrive as bare records. On the native target
/// no such messages exist, so this handler never receives anything.
///
pub fn select_record(
  selector: Selector(payload),
  tag _tag: tag,
  fields _arity: Int,
  mapping _transform: fn(Dynamic) -> payload,
) -> Selector(payload) {
  selector
}

/// Add a catch-all handler to a selector that will be used when no other
/// handler in a selector is suitable for a given message.
///
pub fn select_other(
  selector: Selector(payload),
  mapping handler: fn(Dynamic) -> payload,
) -> Selector(payload) {
  Selector(..selector, catch_all: Some(fn(message) { handler(coerce(message)) }))
}

/// The reserved tag OTP-style system messages are delivered under. Used by
/// the `gleam_otp` package's actor implementation; not intended for
/// general use.
///

pub const system_message_tag = 2

/// Add a handler for a reserved raw message tag. Used by the `gleam_otp`
/// package to receive system messages; not intended for general use.
///

pub fn select_raw_tag(
  selector: Selector(payload),
  tag: Int,
  mapping: fn(message) -> payload,
) -> Selector(payload) {
  let handler = fn(message: RawMessage) { mapping(coerce(message)) }
  Selector(..selector, handlers: [#(tag, handler), ..selector.handlers])
}

/// Send a message to the process with the given pid under a reserved raw
/// tag. Used by the `gleam_otp` package to send system messages; not
/// intended for general use. Returns `False` if the process is not alive.
///

pub fn send_raw_tagged(pid: Pid, tag: Int, message: anything) -> Bool {
  raw_send_tagged(coerce(pid), tag, message)
}

/// Suspends the process calling this function for the specified number of
/// milliseconds.
///
pub fn sleep(milliseconds: Int) -> Nil {
  raw_sleep(milliseconds)
}

/// Suspends the process forever! This may be useful for suspending the
/// main process in a Gleam program when it has no more work to do but we
/// want other processes to continue to work.
///
pub fn sleep_forever() -> Nil {
  // Tag zero is reserved and never carries a message.
  let _ = raw_receive_any([0], -1, False)
  Nil
}

/// Check to see whether the process for a given `Pid` is alive.
///
pub fn is_alive(pid: Pid) -> Bool {
  raw_is_alive(coerce(pid))
}

/// A monitor on another process, created with the `monitor` function.
///
pub opaque type Monitor {
  Monitor(pid: Pid, tag: Int)
}

/// A message received when a monitored process exits.
///
pub type Down {
  ProcessDown(monitor: Monitor, pid: Pid, reason: ExitReason)
}

/// Start monitoring a process so that when the monitored process exits a
/// message is sent to the monitoring process.
///
/// The message is only sent once, when the target process exits. If the
/// process was not alive when this function is called the message will
/// be sent immediately with the reason `noproc`.
///
/// The down message can be received with a selector and the
/// `select_specific_monitor` function.
///
/// The process can be demonitored with the `demonitor_process` function.
///
pub fn monitor(pid: Pid) -> Monitor {
  Monitor(pid: pid, tag: raw_monitor(coerce(pid)))
}

/// Select for a message sent for a given monitor.
///
pub fn select_specific_monitor(
  selector: Selector(payload),
  monitor: Monitor,
  mapping: fn(Down) -> payload,
) -> Selector(payload) {
  let handler = fn(message: RawMessage) {
    let reason: String = coerce(message)
    mapping(ProcessDown(
      monitor: monitor,
      pid: monitor.pid,
      reason: cast_exit_reason(reason),
    ))
  }
  Selector(..selector, handlers: [#(monitor.tag, handler), ..selector.handlers])
}

/// Select for any messages sent for any monitors set up by the selecting
/// process.
///
/// Not yet supported on the native target: use
/// `select_specific_monitor` instead.
///
pub fn select_monitors(
  _selector: Selector(payload),
  _mapping: fn(Down) -> payload,
) -> Selector(payload) {
  panic as "select_monitors is not yet supported on the native target; use select_specific_monitor"
}

/// Remove the monitor for a process so that when the monitored process
/// exits a `Down` message is not sent to the monitoring process.
///
/// If the message has already been sent it is removed from the monitoring
/// process' mailbox.
///
pub fn demonitor_process(monitor monitor: Monitor) -> Nil {
  raw_demonitor(coerce(monitor.pid), monitor.tag)
}

/// Remove a `Monitor` from a `Selector` previously added by
/// `select_specific_monitor`. If the `Monitor` is not in the `Selector`
/// it will be returned unchanged.
///
pub fn deselect_specific_monitor(
  selector: Selector(payload),
  monitor: Monitor,
) -> Selector(payload) {
  Selector(
    ..selector,
    handlers: list.filter(selector.handlers, fn(handler) {
      handler.0 != monitor.tag
    }),
  )
}

fn perform_call(
  subject: Subject(message),
  make_request: fn(Subject(reply)) -> message,
  run_selector: fn(Selector(reply)) -> Result(reply, Nil),
) -> reply {
  let reply_subject = new_subject()
  let assert Ok(callee) = subject_owner(subject)
    as "Callee subject had no owner"

  // Monitor the callee process so we can tell if it goes down (meaning we
  // won't get a reply)
  let monitor = monitor(callee)

  // Send the request to the process over the channel
  send(subject, make_request(reply_subject))

  // Await a reply or handle failure modes (timeout, process down, etc)
  let reply =
    new_selector()
    |> select(reply_subject)
    |> select_specific_monitor(monitor, fn(down) {
      panic as { "callee exited: " <> string.inspect(down) }
    })
    |> run_selector

  let assert Ok(reply) = reply as "callee did not send reply before timeout"

  // Demonitor the process and close the channels as we're done
  demonitor_process(monitor)

  reply
}

/// Send a message to a process and wait a given number of milliseconds for
/// a reply.
///
/// ## Panics
///
/// This function will panic under the following circumstances:
/// - The callee process exited prior to sending a reply.
/// - The callee process did not send a reply within the permitted amount
///   of time.
/// - The subject is a named subject but no process is registered with that
///   name.
///
pub fn call(
  subject: Subject(message),
  waiting timeout: Int,
  sending make_request: fn(Subject(reply)) -> message,
) -> reply {
  perform_call(subject, make_request, selector_receive(_, timeout))
}

/// Send a message to a process and wait for a reply.
///
pub fn call_forever(
  subject: Subject(message),
  make_request: fn(Subject(reply)) -> message,
) -> reply {
  perform_call(subject, make_request, fn(s) { Ok(selector_receive_forever(s)) })
}

/// Creates a link between the calling process and another process.
///
/// When a process crashes any linked processes will also crash. This is
/// useful to ensure that groups of processes that depend on each other all
/// either succeed or fail together.
///
/// Returns `True` if the link was created successfully, returns `False`
/// if the process was not alive and as such could not be linked.
///
pub fn link(pid pid: Pid) -> Bool {
  raw_link(coerce(pid))
}

/// Removes any existing link between the caller process and the target
/// process.
///
pub fn unlink(pid: Pid) -> Nil {
  raw_unlink(coerce(pid))
}

/// A timer that will send a message when it triggers, created with the
/// `send_after` function.
///
pub opaque type Timer {
  Timer(id: Int)
}

/// Send a message over a channel after a specified number of milliseconds.
///
pub fn send_after(subject: Subject(msg), delay: Int, message: msg) -> Timer {
  case subject {
    Subject(raw) -> Timer(raw_send_after(raw, delay, message))
    NamedSubject(Name(tag:, ..)) ->
      Timer(raw_send_after_named(tag, delay, message))
  }
}

/// Values returned when a timer is cancelled.
///
pub type Cancelled {
  /// The timer could not be found. It likely has already triggered.
  ///
  TimerNotFound

  /// The timer was found and cancelled before it triggered.
  ///
  /// The amount of remaining time before the timer was due to be triggered
  /// is returned in milliseconds.
  ///
  Cancelled(time_remaining: Int)
}

/// Cancel a given timer, causing it not to trigger if it has not done
/// already.
///
pub fn cancel_timer(timer: Timer) -> Cancelled {
  case raw_cancel_timer(timer.id) {
    remaining if remaining >= 0 -> Cancelled(remaining)
    _ -> TimerNotFound
  }
}

/// Send an untrappable `kill` exit signal to the target process.
///
pub fn kill(pid: Pid) -> Nil {
  raw_kill(coerce(pid))
}

/// Sends an exit signal to a process, indicating that the process is to
/// shut down.
///
pub fn send_exit(to pid: Pid) -> Nil {
  raw_exit_signal(coerce(pid), "normal")
}

/// Sends an exit signal to a process, indicating that the process is to
/// shut down due to an abnormal reason such as a failure.
///
pub fn send_abnormal_exit(pid: Pid, reason: anything) -> Nil {
  let reason = case decode.run(coerce(reason), decode.string) {
    Ok(text) -> text
    Error(_) -> string.inspect(reason)
  }
  raw_exit_signal(coerce(pid), reason)
}

/// Set whether the current process is to trap exit signals or not.
///
/// When not trapping exits if a linked process crashes the exit signal
/// propagates to the process which will also crash. This is the normal
/// behaviour before this function is called.
///
/// When trapping exits (after this function is called) if a linked process
/// crashes an exit message is sent to the process instead. These messages
/// can be handled with the `select_trapped_exits` function.
///
pub fn trap_exits(trap: Bool) -> Nil {
  raw_trap_exits(trap)
}

/// Register a process under a given name, allowing it to be looked up
/// using the `named` function.
///
/// This function will return an error under the following conditions:
/// - The process for the pid no longer exists.
/// - The name has already been registered.
/// - The process already has a name.
///
pub fn register(pid: Pid, name: Name(message)) -> Result(Nil, Nil) {
  case raw_register(coerce(pid), name.tag) {
    True -> Ok(Nil)
    False -> Error(Nil)
  }
}

/// Un-register a process name, after which the process can no longer be
/// looked up by that name, and both the name and the process can be
/// re-used in other registrations.
///
pub fn unregister(name: Name(message)) -> Result(Nil, Nil) {
  case raw_unregister(name.tag) {
    True -> Ok(Nil)
    False -> Error(Nil)
  }
}

/// Look up a process by registered name, returning the pid if it exists.
///
pub fn named(name: Name(message)) -> Result(Pid, Nil) {
  case raw_named(name.tag) {
    0 -> Error(Nil)
    pid -> Ok(coerce(pid))
  }
}
