import Darwin
import Foundation
import MCP
import Utility

public struct CLIProcessResult: Codable, Equatable, Sendable {
  public var target: String
  public var arguments: [String]
  public var exitCode: Int32
  public var stdout: String
  public var stderr: String

  public init(target: String, arguments: [String], exitCode: Int32, stdout: String, stderr: String)
  {
    self.target = target
    self.arguments = arguments
    self.exitCode = exitCode
    self.stdout = stdout
    self.stderr = stderr
  }
}

public protocol CLIProcessRunning: Sendable {
  func run(target: String, arguments: [String], timeoutSeconds: Int) async throws
    -> CLIProcessResult
}

public struct CLIProcessRunner: CLIProcessRunning {
  private let binDirectory: URL?
  private let environment: [String: String]

  public init(
    binDirectory: URL? = nil, environment: [String: String] = ProcessInfo.processInfo.environment
  ) {
    self.binDirectory = binDirectory
    self.environment = environment
  }

  public func run(target: String, arguments: [String], timeoutSeconds: Int) async throws
    -> CLIProcessResult
  {
    let executable = try executablePath()
    let commandArguments = [target] + arguments
    let subprocessResult: CLISubprocessResult
    do {
      subprocessResult = try await CLISubprocess.runAsync(
        .path(executable.path),
        arguments: commandArguments,
        timeoutSeconds: timeoutSeconds
      )
    } catch let error as CancellationError {
      throw error
    } catch let error as CLIError {
      throw error
    } catch {
      throw CLIError(
        code: .backendUnavailable,
        message: "`apple` CLI could not be started.",
        details: ["target": target]
      )
    }
    return CLIProcessResult(
      target: target,
      arguments: commandArguments,
      exitCode: subprocessResult.exitCode,
      stdout: subprocessResult.stdout,
      stderr: subprocessResult.stderr
    )
  }

  private func executablePath() throws -> URL {
    if let binDirectory {
      return binDirectory.appendingPathComponent("apple")
    }
    if let override = environment["APPLE_CLI_BIN_DIR"], !override.isEmpty {
      return URL(fileURLWithPath: override).appendingPathComponent("apple")
    }
    var size: UInt32 = 0
    _ = _NSGetExecutablePath(nil, &size)
    guard size > 0 else {
      throw CLIError(
        code: .backendUnavailable, message: "Could not locate the running MCP executable.")
    }
    var buffer = [CChar](repeating: 0, count: Int(size))
    guard _NSGetExecutablePath(&buffer, &size) == 0 else {
      throw CLIError(
        code: .backendUnavailable, message: "Could not locate the running MCP executable.")
    }
    let pathBytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
    return URL(fileURLWithPath: String(decoding: pathBytes, as: UTF8.self))
      .resolvingSymlinksInPath()
      .deletingLastPathComponent()
      .appendingPathComponent("apple")
  }
}

public struct CLIToolRunPayload: Codable, Equatable, Sendable {
  public var target: String
  public var exitCode: Int32
  public var ok: Bool
  public var stdout: String
  public var stderr: String
}

// Only these exact paths and value-bearing options can reach the CLI. Listing tools and
// handling calls use the same definitions, including calls made without schema validation.
private struct ReadCommand: Sendable {
  let target: String
  let path: [String]
  let description: String
  let required: [String]
  let optional: [String]
  let limited: Bool

  init(
    _ target: String, _ path: [String], _ description: String,
    required: [String] = [], optional: [String] = [], limited: Bool = false
  ) {
    self.target = target
    self.path = path
    self.description = description
    self.required = required
    self.optional = optional
    self.limited = limited
  }

  var name: String {
    (["apple", target] + path).joined(separator: "_").replacingOccurrences(of: "-", with: "_")
  }

  var tool: Tool {
    var properties: [String: Value] = [
      "timeoutSeconds": .object([
        "type": .string("integer"), "minimum": .int(1), "maximum": .int(120), "default": .int(30),
      ])
    ]
    for key in required + optional {
      properties[key] = .object(["type": .string("string"), "minLength": .int(1)])
    }
    if limited {
      properties["limit"] = .object([
        "type": .string("integer"), "minimum": .int(1), "maximum": .int(100), "default": .int(50),
      ])
    }
    return Tool(
      name: name,
      description: description,
      inputSchema: .object([
        "type": .string("object"),
        "additionalProperties": .bool(false),
        "properties": .object(properties),
        "required": .array(required.map(Value.string)),
      ]),
      annotations: Tool.Annotations(
        readOnlyHint: true, destructiveHint: false, idempotentHint: true, openWorldHint: false)
    )
  }

  func run(_ arguments: [String: Value], using runner: any CLIProcessRunning) async throws
    -> CLIProcessResult
  {
    let keys = required + optional
    guard arguments.keys.allSatisfy({
      keys.contains($0) || $0 == "timeoutSeconds" || (limited && $0 == "limit")
    }) else {
      throw CLIError(code: .validationError, message: "Unsupported argument for this MCP tool.")
    }
    var options = path
    for key in keys {
      guard let value = arguments[key] else {
        if required.contains(key) {
          throw CLIError(code: .validationError, message: "Missing required MCP argument " + key + ".")
        }
        continue
      }
      guard case .string(let text) = value, !text.utf8.contains(0),
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !text.hasPrefix("-")
      else {
        throw CLIError(
          code: .validationError,
          message: "Expected a nonblank string without a leading dash or NUL for " + key + ".")
      }
      // Keep each user value attached to its fixed option, even when it contains spaces or flags.
      options.append("--\(key)=\(text)")
    }
    if limited {
      guard case .int(let limit) = arguments["limit"] ?? .int(50), (1...100).contains(limit) else {
        throw CLIError(code: .validationError, message: "limit must be an integer from 1 to 100.")
      }
      options.append("--limit=\(limit)")
    }
    guard case .int(let timeout) = arguments["timeoutSeconds"] ?? .int(30),
      (1...120).contains(timeout)
    else {
      throw CLIError(
        code: .validationError, message: "timeoutSeconds must be an integer from 1 to 120.")
    }
    return try await runner.run(
      target: target, arguments: options + ["--json"], timeoutSeconds: timeout)
  }
}

public struct AppleMCPAdapter: Sendable {
  private static let commands: [ReadCommand] = [
    .init("notes", ["accounts", "list"], "List Notes accounts."),
    .init("notes", ["folders", "list"], "List Notes folders.", optional: ["account"], limited: true),
    .init("notes", ["list"], "List visible notes.", optional: ["account", "folder"], limited: true),
    .init("notes", ["search"], "Search visible notes by text.",
      required: ["query"], optional: ["account", "folder"], limited: true),
    .init("notes", ["read"], "Read a note by ID.", required: ["id"]),
    .init("calendar", ["calendars", "list"], "List calendars.", optional: ["source"], limited: true),
    .init("calendar", ["events", "list"], "List events between two ISO dates or timestamps.",
      required: ["from", "to"], optional: ["calendar"], limited: true),
    .init("calendar", ["events", "search"], "Search events between two ISO dates or timestamps.",
      required: ["from", "to", "query"], optional: ["calendar"], limited: true),
    .init("calendar", ["events", "read"], "Read a calendar event by ID.", required: ["id"]),
    .init("calendar", ["availability", "check"], "Find conflicts between two ISO timestamps.",
      required: ["from", "to"], optional: ["calendar"], limited: true),
    .init("reminders", ["lists", "list"], "List reminder lists."),
    .init("reminders", ["list"], "List reminders by list, status and due date.",
      optional: ["list", "status", "due-from", "due-to"], limited: true),
    .init("reminders", ["search"], "Search reminders by text.",
      required: ["query"], optional: ["list", "status", "due-from", "due-to"], limited: true),
    .init("reminders", ["read"], "Read a reminder by ID.", required: ["id"]),
    .init("reminders", ["attachments", "list"], "Inspect attachments on a reminder by ID.",
      required: ["id"], limited: true),
    .init("contacts", ["search"], "Search contacts by name.", required: ["query"], limited: true),
    .init("contacts", ["read"], "Read a contact by ID.", required: ["id"]),
    .init("maps", ["favorites", "list"], "List saved Maps favorites.", limited: true),
    .init("maps", ["directions", "preview"], "Build a Maps directions link without opening it.",
      required: ["to"], optional: ["from", "mode"]),
    .init("finder", ["items", "list"], "List items in a directory.", required: ["path"], limited: true),
    .init("finder", ["items", "search"], "Search a directory by name.",
      required: ["path", "query"], limited: true),
    .init("finder", ["items", "metadata"], "Read file metadata.", required: ["path"]),
    .init("numbers", ["documents", "list"], "List Numbers documents in a directory.",
      required: ["path"], limited: true),
    .init("pages", ["documents", "list"], "List Pages documents in a directory.",
      required: ["path"], limited: true),
    .init("keynote", ["presentations", "list"], "List Keynote presentations in a directory.",
      required: ["path"], limited: true),
    .init("facetime", ["calls", "prepare"], "Preview a FaceTime link without calling.",
      required: ["handle"], optional: ["kind"]),
    .init("safari", ["window", "list"], "List Safari windows from the local snapshot."),
    .init("safari", ["window", "tab", "list"], "List tabs in a Safari window snapshot.",
      required: ["window-id"]),
    .init("photos", ["libraries", "list"], "List Photos libraries."),
    .init("photos", ["media-items", "search"], "Search Photos by keyword.",
      required: ["keyword"], limited: true),
    .init("print", ["printers", "list"], "List configured printers.", limited: true),
    .init("print", ["jobs", "list"], "List print jobs.", limited: true),
    .init("clipboard", ["types"], "List the types available on the clipboard."),
    .init("clipboard", ["read"], "Read clipboard text."),
    .init("notifications", ["preview"], "Preview a local notification without sending.",
      required: ["title", "body"], optional: ["subtitle"]),
  ]

  private let runner: any CLIProcessRunning

  public init(runner: any CLIProcessRunning = CLIProcessRunner()) {
    self.runner = runner
  }

  public func tools() -> [Tool] {
    Self.commands.map(\.tool)
  }

  public func callTool(name: String, arguments: [String: Value]) async throws -> CallTool.Result {
    do {
      let structured = try await callToolStructured(name: name, arguments: arguments)
      return toolResult(structured)
    } catch let error as CancellationError {
      throw error
    } catch let error as CLIError {
      return toolResult(errorStructuredContent(error))
    } catch {
      return toolResult(
        errorStructuredContent(
          CLIError(code: .internalError, message: "The CLI adapter failed unexpectedly.")
        )
      )
    }
  }

  private func callToolStructured(name: String, arguments: [String: Value]) async throws -> Value {
    guard let command = Self.commands.first(where: { $0.name == name }) else {
      throw CLIError(code: .unsupportedOperation, message: "Unknown MCP tool.")
    }
    let result = try await command.run(arguments, using: runner)
    return try encodedValue(
      CLIToolRunPayload(
        target: result.target,
        exitCode: result.exitCode,
        ok: result.exitCode == 0,
        stdout: result.stdout,
        stderr: result.stderr
      )
    )
  }

  private func toolResult(_ structured: Value) -> CallTool.Result {
    let object = structured.objectValue ?? [:]
    let ok = object["ok"]?.boolValue ?? true
    let stdout = object["stdout"]?.stringValue ?? ""
    let stderr = object["stderr"]?.stringValue ?? ""
    let text = !stdout.isEmpty ? stdout : (!stderr.isEmpty ? stderr : compactJSONString(structured))
    return CallTool.Result(
      content: [.text(text: text, annotations: nil, _meta: nil)],
      structuredContent: Optional.some(structured),
      isError: !ok
    )
  }

  private func errorStructuredContent(_ error: CLIError) -> Value {
    let envelope = CLIErrorEnvelope(
      error: error.payload,
      meta: ["target": "apple-cli-mcp"]
    )
    return (try? encodedValue(envelope))
      ?? .object([
        "ok": .bool(false),
        "error": .object([
          "code": .string(error.code.rawValue),
          "message": .string(error.message),
        ]),
        "meta": .object(["target": .string("apple-cli-mcp")]),
        "warnings": .array([]),
      ])
  }
}

public enum AppleMCPServerFactory {
  public static func makeServer(
    adapter: AppleMCPAdapter = AppleMCPAdapter(),
    name: String = "apple-cli-mcp",
    version: String = CLIVersion.current
  ) async -> Server {
    let server = Server(
      name: name,
      version: version,
      capabilities: .init(tools: .init())
    )

    await server.withMethodHandler(ListTools.self) { _ in
      ListTools.Result(tools: adapter.tools())
    }

    await server.withMethodHandler(CallTool.self) { params in
      try await adapter.callTool(name: params.name, arguments: params.arguments ?? [:])
    }

    return server
  }
}

private func encodedValue(_ value: some Encodable) throws -> Value {
  let data = try JSONEncoder().encode(value)
  return try JSONDecoder().decode(Value.self, from: data)
}

private func compactJSONString(_ value: Value) -> String {
  let encoder = JSONEncoder()
  encoder.outputFormatting = [.sortedKeys]
  guard let data = try? encoder.encode(value), let text = String(data: data, encoding: .utf8)
  else {
    return "{}"
  }
  return text
}
