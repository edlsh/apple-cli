# Proposed Capability Table

Status: Proposal draft.

## Scope / Purpose

This table records proposed capabilities and high-signal Apple implementation
mechanisms that may support current or future `apple-cli` targets. A proposed
capability is not an accepted capability. Accepted capabilities remain in
`Documentation/Architecture/CapabilityList.md` and target-local
`CapabilityList.md` files.

The table is curated from local framework and system surface discovery. It is
not a raw inventory of every private framework on the system.

## Proposed Capability Table

| Area / Target | Proposed capability direction | Candidate implementation mechanisms | Expected value | Status / risk |
| --- | --- | --- | --- | --- |
| `notes` | Remaining rich Notes surface: richer body formatting and structure mutation, Smart Folder mutation/criteria resolution, broader attachment transforms, Notes archive/import/export, scans/handwriting/audio/transcription workflows, and richer collaboration boundaries. | `NotesShared`, `NotesSupport`, `NotesUI`, `NotesEditor`, `NotesHTML`, `NotesPreviewKit`, `NotesUIServices`, `NotesSiriUI`, `SiriNotebook`, `ExchangeNotes` | Very high: Notes is the private-framework-first app target pattern for local personal knowledge workflows. | Proposed for remaining gaps only; accepted Notes capabilities stay in target-local docs; direct Notes SQLite writes not accepted. |
| `reminders` | Remaining Reminders app-domain refinements: deeper app-state diagnostics, richer Smart List criteria, assignment/share edge cases, template parity, grocery/list intelligence, and Siri/AppIntents alignment where it improves CLI semantics. | `ReminderKit`, `ReminderKitInternal`, `ReminderKitUI`, `RemindersAppIntents`, `RemindersIntentsFramework`, `RemindersUICore`, `SiriNotebook`, `SiriTimeInternal` | High: Reminders is a mature private-mechanism reference target and can guide L2 completeness criteria. | Proposed for expansion/refinement beyond accepted support; production behavior remains target-local ReminderKit; direct Reminders store writes not accepted. |
| `photos` | Semantic media search, OCR search, people/moment insight, enriched export sidecars, and library state beyond PhotoKit/SDEF. | `PhotoLibraryServices`, `PhotoLibraryServicesCore`, `MediaAnalysis`, `MediaAnalysisCore`, `MediaAnalysisPhotosServices`, `MediaAnalysisServices`, `PhotosIntelligence`, `PhotosIntelligenceCore`, `PhotosKnowledgeGraph`, `PhotosGenerativeServices`, `VisualMediaRetrieval`, `CloudPhotoLibrary`, `CloudPhotoServices` | Very high: turns Photos into a local visual knowledge CLI and exceeds public Photos APIs. | Proposed; privacy-heavy; read-first; direct Photos store writes not accepted. |
| Spotlight / search substrate | Cross-target search, semantic indexing, embedding, and index health substrate for app-domain targets. | `Spotlight`, `SpotlightDaemon`, `SpotlightDiagnostics`, `SpotlightEmbedding`, `SpotlightEmbeddingCore`, `SpotlightFoundation`, `SpotlightIndex`, `SpotlightKnowledge`, `SpotlightKnowledgeDaemon`, `SpotlightServices`, `CoreSpotlightAgenticCore`, `OmniSearch`, `OmniSearchClient`, `OmniSearchTypes`, `PrivateSearchCore`, `PrivateSearchClient`, `VectorSearch`, `EmbeddingService`, `SecureVectorStore`, `SearchFoundation` | Very high: shared semantic/search layer for Notes, Photos, Safari, and Finder. | Proposed substrate; must avoid building a cross-target registry or hidden product boundary. |
| iCloud / FileProvider substrate | Sync state, conflicts, pending upload/download, cloud availability, and file-provider diagnostics. | `CloudDocs`, `iCloudDriveCore`, `iCloudDriveService`, `FileProviderDaemon`, `FileProviderTelemetry`, `CloudKitDaemon`, `CloudKitDistributedSync`, `CloudKitSharingManagement`, `CloudServices`, `ProtectedCloudStorage`, `UARPiCloud` | High: explains local/cloud divergence across document and app targets. | Proposed substrate; read-first; no direct sync database writes accepted. |
| AI / Intelligence substrate | Local model, Apple Intelligence, writing, summarization, and private compute diagnostics or read-only capability reporting. | `IntelligencePlatform`, `IntelligencePlatformCore`, `IntelligencePlatformQuery`, `IntelligenceFlow`, `IntelligenceFlowRuntime`, `IntelligenceEngine`, `IntelligenceTasksEngine`, `GenerativeModels`, `GenerativeExperiences`, `GenerativeAssistantCommon`, `GenerativeAssistantEnablementFlow`, `ModelCatalog`, `ModelCatalogRuntime`, `ModelManagerServices`, `PrivateCloudCompute`, `WritingTools`, `TextGeneration`, `TextUnderstanding`, `SummarizationKit` | High research value for AI-era CLI behavior and local capability diagnostics. | Proposed/research; entitlement, asset, account, and service gates likely. |
| `safari` | Deeper browser state, safe browsing, web privacy, content analysis, history/index, and profile diagnostics. | `SafariSafeBrowsing`, `WebContentAnalysis`, `WebPrivacy`, `WebFilterDNS`, `Spotlight`, `SpotlightIndex`, `SearchFoundation` | Medium-high: strengthens Safari beyond SDEF and snapshot reads. | Proposed; browsing data is sensitive; mutations remain target-gated. |
| `maps` | Places, recents, suggestions, saved items, route state, and map intelligence beyond URL open flows. | `GeoServices`, `GeoServicesCore`, `GeoKit`, `MapsSupport`, `MapsIntelligence`, `MapsSuggestions`, `MapsSync`, `MapsUI`, `VectorKit`, `PIRGeoProtos` | Medium-high: richer place and navigation workflows. | Proposed; location privacy and sync behavior require strong boundaries. |
| Calendar / Contacts | Richer app-state diagnostics and private enrichment where public frameworks do not cover app behavior. | `CalendarDatabase`, `CalendarDaemon`, `CalendarFoundation`, `CalendarIntegrationSupport`, `CalendarNotification`, `ContactsPersistence`, `ContactsFoundation`, `ContactsAssistantServices`, `AddressBookCore` | Medium: these targets already have strong mechanisms, but app-private state can improve parity and diagnostics. | Proposed targeted expansion; public frameworks remain valid when complete. |
| iWork targets | Richer Pages, Numbers, and Keynote document content, import/export, and package-level workflows beyond QuickLook/package metadata. | `iWorkXPC`, `OfficeImport`, `QuickLookGeneration`, `QuickLookThumbnailGeneration`, `QuickLookSupport`, `PreviewShellKit` | Medium: improves document automation and conversion. | Proposed; path-bounded only; no broad document mutation without proof. |
| Journal future target | Journal entries, assets, prompts, suggestions, and archive diagnostics. | `JournalShared`, `MomentsIntelligence` | Medium-high: strong local personal knowledge target. | Future target candidate; current accepted target catalog does not include `journal`. |
| Find My future target | Device, item, location, pairing, and lost-mode read/diagnostic workflows. | `FindMyCore`, `FindMyDevice`, `FindMyLocate`, `FindMyCloudKit`, `FindMyBluetooth`, `FMCore`, `FMF`, `FMIPCore`, `FindMyDaemonSupport` | Medium-high: useful device/location diagnostics. | Future target candidate; location and account privacy risk. |
| Home future target | Home devices, automations, Matter state, events, and home intelligence diagnostics. | `HomeKitCore`, `HomeKitDaemon`, `HomeKitBackingStore`, `HomeAI`, `HomeDataModel`, `HomeAutomationInternal`, `HomeKitMatter`, `HomeKitEvents` | Medium-high: useful local smart-home CLI. | Future target candidate; home security impact requires strong gates. |
| Health future target | Health store diagnostics, sleep/cardio domains, orchestration, and wellness summaries. | `HealthDaemon`, `HealthDaemonFoundation`, `HealthKit`, `HealthOrchestration`, `HealthUtilities`, `SleepHealth`, `CardioHealth`, `HealthDomainsTools` | Medium-high: useful but highly sensitive personal data domain. | Future target candidate; likely read-only first with strict privacy boundaries. |
| Wallet / finance future target | Wallet, passes, payment state diagnostics, and finance insights where locally available. | `PassKitCore`, `PassKitServices`, `PassKitUIFoundation`, `WalletBlastDoorSupport`, `FinanceDaemon`, `FinHealthCore`, `FinHealthInsights`, `NanoPassKit` | Medium: useful device/account diagnostics and pass inventory. | Future target candidate; payment and identity risk; mutation unlikely. |
| Shortcuts / workflow future target | Shortcut inventory, workflow inspection, execution planning, and automation diagnostics. | `WorkflowKit`, `WorkflowEditor`, `WorkflowUI`, `WorkflowUICore`, `WorkflowUIServices`, `ShortcutsAgent`, `Shortcut`, `VoiceShortcuts` | Medium-high: complements agent workflows and local automation. | Future target candidate; execution must be explicit and gated. |
| Screen Time future target | Usage, restrictions, limits, and managed settings diagnostics. | `ScreenTimeCore`, `ScreenTimeServiceUI`, `ScreenTimeSettingsFoundation`, `ScreenTimeSettingsServices`, `ScreenTimeUI`, `ManagedSettingsSupport` | Medium: useful device policy and focus diagnostics. | Future target candidate; privacy and parental-control policy sensitive. |
| Weather future target | Local weather data, widgets, alerts, and Weather daemon diagnostics. | `WeatherCore`, `WeatherDaemon`, `WeatherData`, `WeatherFoundation`, `WeatherResources`, `CalendarWeatherKit` | Medium: low mutation risk and useful context. | Future target candidate; read-first. |
| Media future targets | Music, books, podcasts, TV, Shazam, and now-playing local library or playback diagnostics. | `MusicLibrary`, `MusicKitInternal`, `MusicKitPlaybackSupport`, `MediaRemote`, `MediaRemoteDaemonServices`, `NowPlayingUI`, `BookLibraryCore`, `BookDataStore`, `PodcastsKit`, `PodcastServices`, `TVLibrary`, `TVPlayback`, `ShazamCore`, `ShazamInsights` | Medium: useful entertainment and media context for agents. | Future target candidates; playback/external actions must be gated. |

## Proposal Rules

- A row in this table does not add support to `apple-cli`.
- Concrete framework names are evidence for investigation, not public command
  names and not a commitment to link or call those frameworks.
- Accepted commands must still be promoted into target-local architecture and
  capability lists.
- Direct store writes remain unaccepted unless a future target-specific
  decision explicitly accepts that mechanism.
- MCP remains an adapter over the CLI contract and does not own proposed
  capability behavior.

## Related Documents

- [Target Capability Maturity](../Architecture/TargetCapabilityMaturity.md)
- [Capability List](../Architecture/CapabilityList.md)
- [Target Implementation Mechanisms](../Architecture/TargetImplementationMechanisms.md)
