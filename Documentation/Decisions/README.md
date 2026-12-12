# Decisions

These records document upstream decisions at the time they were made.
For the fork's supported targets and authorization rules, see the
[CLI contract](../Architecture/CliContract.md) and the
[MCP adapter](../Architecture/McpAdapterBoundary.md).

## Belongs Here

- adopted architecture and documentation-structure decisions
- decision rationale and tradeoffs
- records of why repository model changes were chosen

## Does Not Belong Here

- current canonical guidance: `../Architecture/`
- open alternatives still under discussion: `../Proposals/`
- rollout checklists and cutovers: `../Migrations/`
- retired material kept only for record: `../Archive/`

## Records

- [No AppleBridgeCore](0001-NoAppleBridgeCore.md)
- [CLI Contract Is Canonical](0002-CliContractIsCanonical.md)
- [MCP Is Adapter, Not Core](0003-McpIsAdapterNotCore.md)
- [App and System Domain Target Catalog](0005-AppAndSystemDomainTargetCatalog.md)
- [Unified Apple Command Tree And Official Swift Mechanics](0007-UnifiedAppleCommandTreeAndOfficialSwiftMechanics.md)
- [Direct Official Package Mechanics](0008-DirectOfficialPackageMechanics.md)
- [MCP Streamable HTTP Uses Hummingbird](0009-McpStreamableHttpUsesHummingbird.md)
- [SDEF Parity And Safety Gates](0010-SDEFParityAndSafetyGates.md)
- [Safari As SDEF Parity Sample Target](0011-SafariAsSDEFParitySampleTarget.md)
- [PhotosCLI Backend Parity](0012-PhotosCLIBackendParity.md)
- [Options Safety Naming And Risk Flags](0013-OptionsSafetyNamingAndRiskFlags.md)
- [DryRun And Risk Flag Safety Model](0015-DryRunAndRiskFlagSafetyModel.md)
- [Target Capability Maturity](0016-TargetCapabilityMaturity.md)
- [Subprocess Execution Boundaries](0017-SubprocessExecutionBoundaries.md)

## Use

Use this subtree for durable records of what was decided and why. Current
architecture truth remains in `../Architecture/`.
