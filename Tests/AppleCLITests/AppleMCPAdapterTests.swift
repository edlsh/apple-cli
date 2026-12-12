import AppleMCPAdapter
import Foundation
import MCP
import Testing
import Utility

@Suite
struct AppleMCPAdapterTests {
  @Test(
    .timeLimit(.minutes(1)),
    arguments: ["9223372036854775808", "-9223372036854775809"],
    ["_meta", "timeoutSeconds", "limit"]
  )
  func mcpServerRejectsIntegersOutsideSignedIntRange(literal: String, field: String) async throws {
    let runner = FakeMCPRunner()
    let requestID = 2
    let numericField = field == "_meta" ? "\"_meta\":{\"sequence\":\(literal)}," : ""
    let numericArgument = field == "_meta" ? "" : ",\"\(field)\":\(literal)"
    let request = Data(
      """
      {"jsonrpc":"2.0","id":\(requestID),"method":"tools/call","params":{\(numericField)"name":"apple_notes_search","arguments":{"query":"meeting"\(numericArgument)}}}
      """.utf8)

    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(Request<CallTool>.self, from: request)
    }
    let response = try await callMCPServer(request, runner: runner)
    #expect(response.id == .number(requestID))
    guard case .failure(let error) = response.result else {
      Issue.record("Expected an SDK invalid-params error for an unsupported integer.")
      return
    }
    #expect(error.code == -32602)
    #expect(runner.calls.isEmpty)
  }

  @Test(arguments: [Int.min, -9_007_199_254_740_993, 0, 9_007_199_254_740_993, Int.max])
  func mcpRequestPreservesInRangeIntegers(integer: Int) throws {
    let request = Data(
      """
      {"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"apple_notes_list","_meta":{"sequence":\(integer)},"arguments":{"sequence":\(integer)}}}
      """.utf8)
    let decoded = try JSONDecoder().decode(Request<CallTool>.self, from: request)
    #expect(decoded.params.arguments?["sequence"] == .int(integer))
    #expect(decoded.params._meta?.fields["sequence"] == .int(integer))
    let encoded = try JSONEncoder().encode(decoded)
    #expect(try JSONDecoder().decode(Request<CallTool>.self, from: encoded) == decoded)
  }

  @Test(.timeLimit(.minutes(1)), arguments: [(1, 1), (100, 120)])
  func mcpServerDecodesNumericArgumentsAtTheirBounds(limit: Int, timeoutSeconds: Int) async throws {
    let runner = FakeMCPRunner()
    let request = Data(
      """
      {"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"apple_notes_list","_meta":{"sequence":\(Int.max)},"arguments":{"limit":\(limit),"timeoutSeconds":\(timeoutSeconds)}}}
      """.utf8)
    let response = try await callMCPServer(request, runner: runner)
    let result = try response.result.get()
    #expect(response.id == .number(2))
    #expect(result.isError == false)
    #expect(
      runner.calls == [
        FakeMCPRunner.Call(
          target: "notes", arguments: ["list", "--limit=\(limit)", "--json"],
          timeoutSeconds: timeoutSeconds)
      ])
  }

  @Test(.timeLimit(.minutes(1)))
  func mcpClientDiscoversNamedReadsAndPassesOnlyTheirOptions() async throws {
    let runner = FakeMCPRunner()
    let adapter = AppleMCPAdapter(runner: runner)
    let server = await AppleMCPServerFactory.makeServer(adapter: adapter)
    let (clientTransport, serverTransport) = await InMemoryTransport.createConnectedPair()
    let client = Client(name: "apple-cli-tests", version: "1.0")

    try await server.start(transport: serverTransport)
    let initializeResult = try await client.connect(transport: clientTransport)
    #expect(initializeResult.serverInfo.name == "apple-cli-mcp")
    #expect(initializeResult.serverInfo.version == CLIVersion.current)
    #expect(initializeResult.capabilities.tools != nil)

    let (tools, _) = try await client.listTools()
    let names = tools.map(\.name)
    #expect(Set(names).count == names.count)
    #expect(!names.contains { $0.hasPrefix("apple_cli_") })
    for tool in tools {
      #expect(tool.annotations.readOnlyHint == true)
      #expect(tool.annotations.destructiveHint == false)
      let schema = try #require(tool.inputSchema.objectValue)
      #expect(schema["additionalProperties"] == .bool(false))
      let properties = try #require(schema["properties"]?.objectValue)
      #expect(properties["arguments"] == nil)
      #expect(properties["target"] == nil)
      #expect(!properties.keys.contains { $0.hasPrefix("allow-") })
    }

    let search = try #require(tools.first { $0.name == "apple_notes_search" })
    #expect(search.inputSchema.objectValue?["required"] == .array([.string("query")]))
    let context: RequestContext<CallTool.Result> = try await client.callTool(
      name: search.name,
      arguments: [
        "query": .string("private-canary --allow-write"),
        "folder": .string("My notes"), "timeoutSeconds": .int(9),
      ])
    let result = try await context.value
    #expect(result.isError == false)
    let object = try #require(result.structuredContent?.objectValue)
    #expect(object["target"] == .string("notes"))
    #expect(object["exitCode"] == .int(0))
    #expect(object["stdout"]?.stringValue?.contains("stub") == true)
    let response = String(decoding: try JSONEncoder().encode(result), as: UTF8.self)
    #expect(!response.contains("private-canary"))
    #expect(
      runner.calls == [
        FakeMCPRunner.Call(
          target: "notes",
          arguments: [
            "search", "--query=private-canary --allow-write", "--folder=My notes", "--limit=50",
            "--json",
          ],
          timeoutSeconds: 9)
      ])
    await server.stop()
    await client.disconnect()
  }

  @Test func mcpRejectsUnlistedCommandsAndArgumentsBeforeLaunch() async throws {
    let runner = FakeMCPRunner()
    let adapter = AppleMCPAdapter(runner: runner)
    let raw: [String: Value] = [
      "target": .string("notes"), "arguments": .array([.string("delete"), .string("--allow-write")]),
    ]
    let removed = try await adapter.callTool(name: "apple_cli_run", arguments: raw)
    #expect(removed.isError == true)
    #expect(
      removed.structuredContent?.objectValue?["error"]?.objectValue?["code"]
        == .string(CLIErrorCode.unsupportedOperation.rawValue))
    let invalid: [[String: Value]] = [
      [:], ["query": .string("--allow-write")], ["query": .string("note\0id")],
      ["query": .array([.string("note")])], ["query": .string("note"), "allow-write": .bool(true)],
      ["query": .string("note"), "arguments": .array([])],
      ["query": .string("note"), "limit": .int(0)],
      ["query": .string("note"), "timeoutSeconds": .string("10")],
    ]
    for arguments in invalid {
      let result = try await adapter.callTool(name: "apple_notes_search", arguments: arguments)
      #expect(result.isError == true)
      #expect(
        result.structuredContent?.objectValue?["error"]?.objectValue?["code"]
          == .string(CLIErrorCode.validationError.rawValue))
    }
    #expect(runner.calls.isEmpty)
  }

  @Test func mcpUnexpectedRunnerErrorsDoNotExposePrivateDescriptions() async throws {
    let error = NSError(
      domain: "SyntheticRunnerFailure", code: 42,
      userInfo: [NSLocalizedDescriptionKey: "private-error-canary /tmp/private-path-canary"])
    let adapter = AppleMCPAdapter(runner: FailingMCPRunner(error: error))
    let result = try await adapter.callTool(
      name: "apple_notes_list", arguments: [:])
    let object = try #require(result.structuredContent?.objectValue)
    let payload = try #require(object["error"]?.objectValue)
    let response = String(decoding: try JSONEncoder().encode(result), as: UTF8.self)

    #expect(result.isError == true)
    #expect(payload["code"]?.stringValue == CLIErrorCode.internalError.rawValue)
    #expect(!response.contains("private-error-canary"))
    #expect(!response.contains("private-path-canary"))
  }

  @Test func mcpTypedRunnerErrorsPreserveRecoveryDetails() async throws {
    let adapter = AppleMCPAdapter(
      runner: FailingMCPRunner(
        error: CLIError(
          code: .unsafeMutationRefused, message: "Explicit authorization is required.",
          details: ["required_flag": "allow-persistent-action"])))
    let result = try await adapter.callTool(
      name: "apple_notes_list", arguments: [:])
    let object = try #require(result.structuredContent?.objectValue)
    let payload = try #require(object["error"]?.objectValue)

    #expect(result.isError == true)
    #expect(payload["code"]?.stringValue == CLIErrorCode.unsafeMutationRefused.rawValue)
    #expect(payload["message"]?.stringValue == "Explicit authorization is required.")
    #expect(
      payload["details"]?.objectValue?["required_flag"]?.stringValue == "allow-persistent-action")
  }
}

private func callMCPServer(_ request: Data, runner: FakeMCPRunner) async throws -> Response<CallTool> {
  let server = await AppleMCPServerFactory.makeServer(adapter: AppleMCPAdapter(runner: runner))
  let (clientTransport, serverTransport) = await InMemoryTransport.createConnectedPair()
  do {
    try await server.start(transport: serverTransport)
    try await clientTransport.connect()
    var messages = await clientTransport.receive().makeAsyncIterator()
    let initialize = Data(
      """
      {"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"\(Version.latest)","capabilities":{},"clientInfo":{"name":"apple-cli-integer-tests","version":"1.0"}}}
      """.utf8)
    try await clientTransport.send(initialize)
    let initialized = try #require(try await messages.next())
    _ = try JSONDecoder().decode(Response<Initialize>.self, from: initialized).result.get()
    try await clientTransport.send(Data(#"{"jsonrpc":"2.0","method":"notifications/initialized"}"#.utf8))
    try await clientTransport.send(request)
    let data = try #require(try await messages.next())
    let response = try JSONDecoder().decode(Response<CallTool>.self, from: data)
    await server.stop()
    await clientTransport.disconnect()
    return response
  } catch {
    await server.stop()
    await clientTransport.disconnect()
    throw error
  }
}

private struct FailingMCPRunner: CLIProcessRunning {
  var error: any Error

  func run(target: String, arguments: [String], timeoutSeconds: Int) async throws
    -> CLIProcessResult
  {
    throw error
  }
}

private final class FakeMCPRunner: CLIProcessRunning, @unchecked Sendable {
  struct Call: Equatable, Sendable {
    var target: String
    var arguments: [String]
    var timeoutSeconds: Int
  }

  private let lock = NSLock()
  private var recordedCalls: [Call] = []
  var calls: [Call] { lock.withLock { recordedCalls } }

  func run(target: String, arguments: [String], timeoutSeconds: Int) async throws
    -> CLIProcessResult
  {
    lock.withLock {
      recordedCalls.append(Call(target: target, arguments: arguments, timeoutSeconds: timeoutSeconds))
    }
    return CLIProcessResult(
      target: target,
      arguments: arguments,
      exitCode: 0,
      stdout: #"{"meta":{"target":"\#(target)"},"ok":true,"warnings":[],"data":{"stub":true}}"#,
      stderr: ""
    )
  }
}
