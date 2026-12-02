import CryptoKit
import Darwin
import Foundation
import Metal
import SevraAI
import SevraCore
import SevraNativeAI
import SevraSplash
import SevraSplashText

/// The engine's memory, chosen each time an engine starts from the memory free then: free less
/// what everything else keeps, within 8 GiB 64 MiB to 20 GiB. Writing speed grows with it up to about
/// 19 GiB, measured on a 48 GiB Mac at 64K of context (records/plans/engine-memory-sliding-size).
package enum EngineMemory {
  static let gibibyte: UInt64 = 1024 * 1024 * 1024
  /// The smallest engine: slow, but it answers. 8 GiB alone held 15 tokens short of 64K on
  /// Splash 1.7.3, whose one-lane scratch and page-rounded plan take a little more; 64 MiB
  /// more holds 64K with room for other GPUs' scratch. Splash 1.7.4 starts at 64K on it too.
  package static let floor = 8 * gibibyte + 64 * 1024 * 1024
  /// Beyond this the speed hardly grows, and the memory serves other apps better.
  package static let cap = 20 * gibibyte
  /// What a start leaves for everything else on the Mac.
  package static let headroom = 4 * gibibyte
  /// The least growth worth a restart.
  package static let step = 4 * gibibyte
  /// The size for `sevra header make` and harnesses, and the largest engine that grows.
  package static let fixed = 12 * gibibyte
  /// The Macs that get 64K of context.
  package static let largeMac = 48 * gibibyte
  static let rule = "free less 4 GiB, 8 GiB 64 MiB to 20 GiB, at start"
  package static func choose(reclaimable: UInt64?) -> UInt64 {
    guard let reclaimable, reclaimable > headroom + floor else { return floor }
    let whole = (reclaimable - headroom) / gibibyte * gibibyte
    return max(floor, min(cap, whole))
  }
  /// Whether a loaded engine should start again larger: only a small one, and only by a step.
  /// Measured from whole GiB, so the floor's 64 MiB does not hold back its growth to 12 GiB.
  package static func grows(loaded: UInt64, chosen: UInt64) -> Bool {
    loaded <= fixed && chosen >= loaded / gibibyte * gibibyte + step
  }
  /// The size for an engine starting now. An engine that is stopping, in this process or in
  /// another Sevra that is still running, gives its memory back over about a second, and a
  /// start that read the memory in that second would choose a smaller, slower engine. So
  /// while the reading is below the largest size and still rising, wait for it, for at most
  /// two seconds. A `sevra` that has already exited has given its memory back.
  @Sendable static func now() -> UInt64 {
    settled(read: ProductAI.reclaimableBytes, pause: { Thread.sleep(forTimeInterval: 0.25) })
  }
  package static func settled(read: () -> UInt64?, pause: () -> Void) -> UInt64 {
    var reading = read()
    for _ in 0..<8 where choose(reclaimable: reading) < cap {
      pause()
      let next = read()
      let rose = (next ?? 0) > (reading ?? 0) + 256 * 1024 * 1024
      reading = next
      if !rose { break }
    }
    return choose(reclaimable: reading)
  }
  /// For trying a smaller Mac on a larger one. `SEVRA_ACT_AS_MEMORY_GIB` lowers the Mac's
  /// memory and `SEVRA_ACT_AS_FREE_GIB` the free memory this process sees. Each only ever
  /// lowers the real reading, so nothing is sized to memory the Mac does not have.
  package static func lowered(_ real: UInt64, by name: String) -> UInt64 {
    guard let text = ProcessInfo.processInfo.environment[name], let whole = UInt64(text), whole > 0
    else { return real }
    return min(real, whole * gibibyte)
  }
  package static var physicalBytes: UInt64 {
    lowered(ProcessInfo.processInfo.physicalMemory, by: "SEVRA_ACT_AS_MEMORY_GIB")
  }
  /// The loaded engine's memory is not free, so this reading is conservative.
  @Sendable static func growsNow(loaded: UInt64) -> Bool {
    grows(loaded: loaded, chosen: choose(reclaimable: ProductAI.reclaimableBytes()))
  }
}

enum NativeProductResources {
  private struct Manifest: Decodable {
    let schemaVersion: Int
    let release: String
    let commit: String
    let engineFiles: [String: String]
    let grammarSHA256: String
  }
  private static var resourceRoot: URL {
    SplashRuntimeResources.resourceRoot
  }
  private static func layout() throws -> (Manifest, URL, URL) {
    let data = try Data(contentsOf: resourceRoot.appendingPathComponent("native-runtime.json"))
    try require(data.count < 16384, "resources", "The native runtime manifest is oversized.")
    let manifest = try JSONDecoder().decode(Manifest.self, from: data)
    try require(
      manifest.schemaVersion == 1 && manifest.release == "1.7.5"
        && manifest.commit == "c04c7ce1a3365d8d794fca068533947c869b6867"
        && Set(manifest.engineFiles.keys) == ["splash", "splash.metallib", "host-step.metallib"],
      "resources", "The installed runtime does not match this version of Sevra.")
    let contents = SplashRuntimeResources.installedBundleContents
    let executable = SplashRuntimeResources.executableDirectory
    let engine =
      contents?.appendingPathComponent("Helpers/Splash/splash")
      ?? executable.appendingPathComponent("NativeRuntime/engine/splash")
    let grammar =
      contents?.appendingPathComponent("Frameworks/libllguidance.dylib")
      ?? executable.appendingPathComponent("NativeRuntime/libllguidance.dylib")
    return (manifest, engine, grammar)
  }
  static func configuration(modelsRoot: URL) throws -> NativeWorkbookModel.Configuration {
    try SplashModelSetup.checkHardware()
    let (manifest, engine, grammar) = try layout()
    let context: ContextBudget.Profile =
      EngineMemory.physicalBytes >= EngineMemory.largeMac
      ? .evaluation64K : .evaluation32K
    return .init(
      engine: engine, engineFiles: manifest.engineFiles, grammarLibrary: grammar,
      grammarSHA256: manifest.grammarSHA256, modelsRoot: modelsRoot,
      memoryBytes: EngineMemory.fixed,
      memoryChoice: .init(
        rule: EngineMemory.rule, choose: EngineMemory.now, grows: EngineMemory.growsNow),
      contextBudget: .init(profile: context), reasoning: .bounded512,
      modelLayout: .installed, contextMaintenanceEnabled: true)
  }
  /// What a prepared header has to match in this build, known without the model.
  static func headerIdentity() throws -> PromptHeader.Identity {
    let (manifest, _, _) = try layout()
    return try .init(
      engineSHA256: manifest.engineFiles["splash"] ?? "",
      activations: NativeWorkbookModel.Activations.bf16.rawValue, reasoning: .bounded512)
  }
  /// Present and matching, absent or mismatched. A development build may have none.
  static func headerState() throws -> PromptHeader.State {
    PromptHeader.state(at: PromptHeader.location(), identity: try headerIdentity())
  }
  /// `sevra header make`: finds the header for this build in `output`, or makes it there with
  /// the installed model and this build's engine and launch values.
  static func makeHeader(output: URL, modelsRoot: URL, progress: (String) -> Void) throws -> Value {
    let identity = try headerIdentity()
    let pack = try SplashModelPack.selected()
    guard
      FileManager.default.fileExists(
        atPath: modelsRoot.appendingPathComponent(pack.name + "/model.json").path)
    else {
      if case .present(let folder, let manifest) = PromptHeader.state(at: output, identity: identity) {
        return report(folder, manifest, made: false)
      }
      throw SevraError(
        "model_missing",
        "The local model is not installed, so no prompt header can be made. Download it in Sevra's Model Settings or with sevra model-setup, then run this again."
      )
    }
    // After the model check, so a Mac without the model, such as hosted CI, packages without one.
    let configuration = try Self.configuration(modelsRoot: modelsRoot)
    let assembly = try SplashModelPreparation.installed(pack: pack, modelsRoot: modelsRoot)
    let frontend = try SplashTextFrontend(modelFolder: assembly.appendingPathComponent("tokenizer"))
    if case .present(let folder, let manifest) = PromptHeader.state(at: output, identity: identity),
      manifest.assemblyKey == PromptHeader.assemblyKey(assembly)
    {
      // A header made by an earlier tokenizer has the same inputs and other tokens. The app
      // would refuse it, so it is made again here instead of being sealed into the build.
      let tokens = try PromptHeader.tokens(frontend: frontend, reasoning: configuration.reasoning)
      if tokens.count == manifest.tokens, PromptHeader.tokenDigest(tokens) == manifest.tokenSHA256 {
        return report(folder, manifest, made: false)
      }
      progress("The saved prompt header was made by an earlier tokenizer. Making it again.")
      try FileManager.default.removeItem(at: folder)
    }
    // The app's own lock: no Sevra process loads a model while this one holds it.
    let support = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
      "Library/Application Support/Sevra")
    try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
    let lock = Darwin.open(
      support.appendingPathComponent("inference.lock").path,
      O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, 0o600)
    try require(lock >= 0, "model_lock", "Cannot open the local inference lock.")
    defer { Darwin.close(lock) }
    try require(
      flock(lock, LOCK_EX | LOCK_NB) == 0, "model_busy",
      "Another Sevra process has the model loaded. Quit it or unload the model, then try again.")
    // The engine is sized as the app sizes it, up to the usual 12 GiB, so a Mac with less
    // free memory can still make its header with the smaller engine it would chat with.
    let engineBytes = min(
      configuration.memoryBytes, EngineMemory.choose(reclaimable: ProductAI.reclaimableBytes()))
    let (folder, manifest) = try PromptHeader.make(
      identity: identity, output: output, engine: configuration.engine, assembly: assembly,
      frontend: frontend, reasoning: configuration.reasoning,
      activations: configuration.activations.rawValue,
      contextTokens: configuration.contextBudget.contextTokens,
      memoryBytes: engineBytes, progress: progress)
    return report(folder, manifest, made: true)
  }
  private static func report(_ folder: URL, _ manifest: PromptHeader.Manifest, made: Bool) -> Value {
    .object([
      "folder": .string(folder.path), "made": .bool(made), "inputs": .string(manifest.inputs),
      "tokens": .number(Double(manifest.tokens)), "bytes": .number(Double(manifest.dataBytes)),
      "cacheName": .string(manifest.cacheName),
    ])
  }
  static func check(validateMetal: Bool) throws -> Value {
    let (manifest, engine, grammar) = try layout()
    for (name, hash) in manifest.engineFiles {
      try verify(engine.deletingLastPathComponent().appendingPathComponent(name), hash)
    }
    try verify(grammar, manifest.grammarSHA256)
    let pack = try SplashModelPack.selected()
    try pack.validate()
    for (name, bundle) in [
      ("template-patch", "Sevra_SevraSplashText"),
      ("json-slices", "Sevra_SevraSplashGrammar"),
    ] {
      _ = try SplashRuntimeResources.resource(name, extension: "json", bundle: bundle)
    }
    let hub = resourceRoot.appendingPathComponent("swift-transformers_Hub.bundle")
    try require(
      FileManager.default.fileExists(atPath: hub.path), "resources",
      "Tokenizer resources are missing.")
    guard let library = dlopen(grammar.path, RTLD_NOW | RTLD_LOCAL) else {
      throw SevraError("resources", "The installed grammar library cannot be loaded.")
    }
    defer { dlclose(library) }
    guard let symbol = dlsym(library, "llg_get_version") else {
      throw SevraError("resources", "The installed grammar library is incompatible.")
    }
    let version = unsafeBitCast(symbol, to: (@convention(c) () -> UnsafePointer<CChar>?).self)
    try require(
      version().map { String(cString: $0).contains("llguidance@1.8.0") } == true,
      "resources", "The installed grammar version is incompatible.")
    var kernels = 0
    if validateMetal {
      try SplashModelSetup.checkHardware()
      guard let device = MTLCreateSystemDefaultDevice() else {
        throw SevraError("resources", "A Metal-capable device is required.")
      }
      for name in ["splash.metallib", "host-step.metallib"] {
        let loaded = try device.makeLibrary(
          URL: engine.deletingLastPathComponent().appendingPathComponent(name))
        try require(
          !loaded.functionNames.isEmpty, "resources", "An installed Metal library is empty.")
        kernels += loaded.functionNames.count
      }
    }
    return .object([
      "backend": .string("splash"), "runtimeDigests": .bool(true),
      "tokenizerResources": .bool(true), "grammarLibrary": .bool(true),
      "metalLibrary": validateMetal ? .bool(true) : .null,
      "kernelCount": .number(Double(kernels)), "selectedModel": .string(pack.name),
      "promptHeader": try headerState().report,
    ])
  }
  private static func verify(_ file: URL, _ digest: String) throws {
    try require(digest.count == 64, "resources", "A runtime digest is missing.")
    let handle = try FileHandle(forReadingFrom: file)
    defer { try? handle.close() }
    var hash = SHA256()
    var count = 0
    while let bytes = try handle.read(upToCount: 1024 * 1024), !bytes.isEmpty {
      count += bytes.count
      try require(count <= 128 * 1024 * 1024, "resources", "A native runtime file is oversized.")
      hash.update(data: bytes)
    }
    try require(
      hash.finalize().map { String(format: "%02x", $0) }.joined() == digest,
      "resources", "Installed runtime verification failed: " + file.lastPathComponent)
  }
}
