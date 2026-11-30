import CryptoKit
import Foundation

/// A portable program is inert data until a native host grants its exact saved version access.
public struct NativeAppDataset: Codable, Equatable, Sendable {
  public var title: String
  public var columns: [Column]
  public var writable: Bool
  public var datasetID: String?
  public init(from decoder: Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    title = try values.decode(String.self, forKey: .title)
    columns = try values.decode([Column].self, forKey: .columns)
    writable = try values.decodeIfPresent(Bool.self, forKey: .writable) ?? false
    datasetID = try values.decodeIfPresent(String.self, forKey: .datasetID)
  }
  public init(title: String, columns: [Column], writable: Bool = false, datasetID: String? = nil) {
    self.title = title
    self.columns = columns
    self.writable = writable
    self.datasetID = datasetID
  }
}

public struct NativeAppPackage: Codable, Equatable, Sendable {
  public var sdkVersion: Int
  public var name: String
  public var source: String
  public var datasets: [String: NativeAppDataset]
  public var images: [String: String]?
  public var views: [String: VisualDefinition]?
  public var excelBehavior: ExcelBehavior?
  public init(
    name: String, source: String, datasets: [String: NativeAppDataset] = [:],
    images: [String: String]? = nil, views: [String: VisualDefinition]? = nil
  ) {
    sdkVersion = 1
    self.name = name
    self.source = source
    self.datasets = datasets
    self.images = images
    self.views = views
  }
  public var digest: String {
    let data = (try? encoded(self).json()) ?? ""
    return SHA256.hash(data: Data(data.utf8)).map { String(format: "%02x", $0) }.joined()
  }
  public func validate() throws {
    try validateExcelBehaviorBindings()
    try require(sdkVersion == 1, "app_sdk", "This app requires an unsupported Sevra SDK.")
    try require(
      !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && name.utf8.count <= 200,
      "app_package", "Use an app name of 1 to 200 bytes.")
    try require(
      !source.isEmpty && source.utf8.count <= 524_288 && !source.contains("\0"),
      "app_package", "Use bundled JavaScript source up to 512 KiB.")
    try require(datasets.count <= 16, "app_package", "An app can bind up to 16 tables.")
    if let images {
      try require(images.count <= 8, "app_package", "An app can bind up to eight images.")
      for (alias, id) in images {
        try require(
          alias.range(of: "^[a-z][a-zA-Z0-9_]{0,63}$", options: .regularExpression) != nil
            && !id.isEmpty && id.utf8.count <= 256,
          "app_package", "Use a short image alias and its workbook asset ID.")
      }
    }
    if let views {
      try require(views.count <= 8, "app_package", "An app can declare up to eight views.")
      for (alias, view) in views {
        try require(
          alias.range(of: "^[a-z][a-zA-Z0-9_]{0,63}$", options: .regularExpression) != nil,
          "app_package", "Use a short letter-based view alias.")
        try view.validate(appAliases: Set(datasets.keys))
        if let mappings = view.work?.thumbnailAliases {
          try require(
            mappings.values.allSatisfy { images?[$0] != nil },
            "visual_image", "Record thumbnails may only use declared app image aliases.")
        }
        let descriptors = view.queries
        for descriptor in descriptors {
          let query = try visualQuery(descriptor, appAliases: Set(datasets.keys))
          let references = Set(
            query.selections.compactMap(\.column)
              + query.filters.map(\.column) + query.groups + Array(query.projections.keys)
              + query.joins.map(\.left))
          for ref in references {
            try require(
              query.sources.indices.contains(ref.source)
                && datasets[query.sources[ref.source].dataset]?.columns.contains(where: {
                  $0.id == ref.column && $0.formula == nil
                }) == true, "visual_query",
              "The view selects a field outside its declared stored columns.")
          }
          for (index, join) in query.joins.enumerated() {
            try require(
              datasets[query.sources[index + 1].dataset]?.columns.contains(where: {
                $0.id == join.right && $0.formula == nil
              }) == true, "visual_query", "Use a declared right-hand join key.")
          }
        }
      }
      try validateVisualLinks(views)
    }
    for (alias, binding) in datasets {
      try require(
        alias.range(of: "^[a-z][a-zA-Z0-9_]{0,63}$", options: .regularExpression) != nil,
        "app_package", "Use short letter-based dataset aliases.")
      try require(
        !binding.title.isEmpty && binding.title.utf8.count <= 200,
        "app_package", "Each table needs a bounded title.")
      try ManagedDatasetSchema.validateColumns(binding.columns)
      try require(
        !binding.columns.isEmpty && binding.columns.count <= 50,
        "app_package", "Declare 1 to 50 columns per binding.")
      if let id = binding.datasetID {
        try require(!id.isEmpty && id.utf8.count <= 256, "app_package", "Invalid bound table ID.")
      }
    }
  }
  private func validateVisualLinks(_ views: [String: VisualDefinition]) throws {
    func type(_ query: DatasetQuery, column: QueryColumn) -> String? {
      query.projections[column]?.type
        ?? datasets[query.sources[column.source].dataset]?
        .columns.first(where: { $0.id == column.column })?.type
    }
    var drivenFilters: Set<String> = []
    for (id, view) in views {
      guard let chart = view.chart, let links = chart.links, !links.isEmpty else { continue }
      let source = try visualQuery(chart.query, appAliases: Set(datasets.keys))
      for link in links {
        try require(
          drivenFilters.insert(link.viewID + "/" + String(link.filterIndex)).inserted,
          "visual_links", "Each linked filter has one selection source.")
        guard let destination = views[link.viewID]?.chart else {
          throw SevraError("visual_links", "Choose another declared chart as the link target.")
        }
        let target = try visualQuery(destination.query, appAliases: Set(datasets.keys))
        guard target.filters.indices.contains(link.filterIndex),
          let selection = source.selections.first(where: {
            $0.id == (link.field == "x" ? chart.x : chart.series)
          }),
          selection.aggregate == nil, let reference = selection.column,
          target.filters[link.filterIndex].op == "eq",
          type(source, column: reference)
            == type(target, column: target.filters[link.filterIndex].column)
        else {
          throw SevraError(
            "visual_links", "Link compatible category fields to declared equality filters.")
        }
      }
      var visited: Set<String> = []
      var stack = links.map(\.viewID)
      while let target = stack.popLast() {
        try require(target != id, "visual_links", "Linked chart filters cannot contain a cycle.")
        if visited.insert(target).inserted {
          stack += views[target]?.chart?.links?.map(\.viewID) ?? []
        }
      }
    }
  }

  public static func load(from url: URL) throws -> Self {
    let handle = try FileHandle(forReadingFrom: url)
    defer { try? handle.close() }
    let data = try handle.read(upToCount: 1_048_577) ?? Data()
    return try decode(data)
  }
  public static func decode(_ data: Data) throws -> Self {
    try require(data.count <= 1_048_576, "app_package", "App package exceeds 1 MiB.")
    try Value.requireDepth(String(decoding: data, as: UTF8.self))
    let package = try JSONDecoder().decode(Self.self, from: data)
    try package.validate()
    return package
  }
}

/// Unforgeable by script. The native owner must hold this object for every operation.
/// Revocation is nonblocking for the UI. Admission and the final commit guard check this grant.
public final class NativeAppAccess: @unchecked Sendable {
  public let spaceID: String
  public let version: Int
  public let package: NativeAppPackage
  public let workbookID: String
  private let physicalID: String
  private let permission: @Sendable () -> Bool
  private let lock = NSRecursiveLock()
  private var enabled = true
  private var tableDefinitionID: String?
  var tableOperation = false
  var requestSourceID: String?
  public init(
    workbook: Workbook, space: Space, permission: @escaping @Sendable () -> Bool = { true }
  ) throws {
    guard let package = space.definition.app else {
      throw SevraError("app", "This space is not an app.")
    }
    try package.validate()
    self.spaceID = space.id
    self.version = space.version
    self.package = package
    self.workbookID = workbook.id
    self.physicalID = try Self.physicalIdentity(workbook)
    self.permission = permission
  }
  /// The workbook's file on this Mac, wherever it is named: its volume and file number. A
  /// rename or a move keeps both, so a grant follows the workbook the person renamed. A copy
  /// or a replaced file has another number and starts with no grant.
  public static func fileIdentity(_ book: Workbook) throws -> String {
    let url = book.url.appendingPathComponent("workbook.sqlite").resolvingSymlinksInPath()
    let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
    return "\(attributes[.systemNumber] ?? ""):\(attributes[.systemFileNumber] ?? "")"
  }
  public static func physicalIdentity(_ book: Workbook) throws -> String {
    let url = book.url.appendingPathComponent("workbook.sqlite").resolvingSymlinksInPath()
    let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
    return "\(url.path):\(attributes[.systemNumber] ?? ""):\(attributes[.systemFileNumber] ?? "")"
  }
  /// A typed workbook operation reuses the data broker, without creating an app or a device grant.
  /// Only the core constructs this scope; it cannot be serialized or supplied by JavaScript.
  init(workbook: Workbook, table: Dataset, requestSourceID: String?, cancellation: Cancellation)
    throws
  {
    spaceID = "table:" + table.id
    version = table.version
    package = NativeAppPackage(
      name: table.title, source: "",
      datasets: [
        "table": .init(
          title: table.title, columns: table.columns, writable: true, datasetID: table.id)
      ])
    workbookID = workbook.id
    physicalID = try Self.physicalIdentity(workbook)
    permission = { !cancellation.isCancelled }
    tableDefinitionID = table.definitionID
    tableOperation = true
    self.requestSourceID = requestSourceID
  }
  public func revoke() {
    lock.lock()
    enabled = false
    lock.unlock()
  }
  func authorized<T>(_ book: Workbook, allowRevokedDraft: Bool = false, _ body: () throws -> T)
    throws -> T
  {
    lock.lock()
    let permitted = enabled || allowRevokedDraft
    lock.unlock()
    try require(
      permitted && (allowRevokedDraft || permission()) && book.id == workbookID
        && Self.physicalIdentity(book) == physicalID, "app_permission", "App access was revoked.")
    if let tableDefinitionID {
      let table = try book.dataset(package.datasets["table"]!.datasetID!)
      try require(
        !table.archived && table.definitionID == tableDefinitionID, "stale_revision",
        "The table schema changed. Inspect it again.")
      return try body()
    }
    let current = try book.space(spaceID)
    try require(
      current.version == version && current.definition.app?.digest == package.digest,
      "app_changed", "This app changed. Review and enable the new version.")
    return try body()
  }
  func binding(_ alias: String, write: Bool = false) throws -> NativeAppDataset {
    guard let binding = package.datasets[alias], binding.datasetID != nil else {
      throw SevraError("app_permission", "Use a declared table alias: " + String(alias.prefix(120)))
    }
    try require(
      !write || binding.writable, "app_permission",
      "The app declares " + String(alias.prefix(120))
        + " as read-only (writable:false). This update or action needs writable:true in that table binding. Saving a corrected version still requires access review."
    )
    return binding
  }
}

extension Workbook {
  /// Permission labels come from workbook authority, never package-authored display names.
  public func nativeAppTableTitles(_ package: NativeAppPackage) throws -> [String: String] {
    try package.validate()
    return try synchronized {
      try db.readTransaction {
        var titles: [String: String] = [:]
        for (alias, binding) in package.datasets {
          guard let id = binding.datasetID else {
            throw SevraError("app_permission", "This app has an unbound table.")
          }
          let table = try dataset(id)
          try require(
            !table.archived && table.columns == binding.columns, "app_schema",
            "A requested table changed. Update this app before enabling it.")
          titles[alias] = table.title
        }
        return titles
      }
    }
  }

  public func nativeAppImageTitles(_ package: NativeAppPackage) throws -> [String: String] {
    try package.validate()
    return try (package.images ?? [:]).mapValues { try nativeAppImageAsset($0).name }
  }

  public func nativeAppImageURL(_ access: NativeAppAccess, alias: String) throws -> URL {
    try synchronized {
      try access.authorized(self) {
        guard let id = access.package.images?[alias] else {
          throw SevraError("app_permission", "Use a declared workbook image alias.")
        }
        let image = try nativeAppImageAsset(id)
        let file = try safePath(image.path)
        try require(
          try file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true,
          "app_image", "The included image file is unavailable.")
        return file
      }
    }
  }

  public func nativeAppImageRead(_ access: NativeAppAccess, alias: String) throws -> ImageAssetRead
  {
    try synchronized {
      try access.authorized(self) {
        guard let id = access.package.images?[alias] else {
          throw SevraError("app_permission", "Use a declared workbook image alias.")
        }
        return try imageAssetRead(includedImage(id))
      }
    }
  }

  func nativeAppImageReference(_ access: NativeAppAccess, alias: String) throws -> ImageReference {
    try synchronized {
      try access.authorized(self) {
        guard let id = access.package.images?[alias] else {
          throw SevraError("app_permission", "Use a declared workbook image alias.")
        }
        _ = try includedImage(id)
        guard
          let source = try db.scalar(
            "SELECT id FROM items WHERE asset_id=? AND category='source' ORDER BY rowid LIMIT 1",
            [.string(id)]
          ).string
        else { throw SevraError("visual_image", "This image has no captured source.") }
        return ImageReference(sourceID: source, assetID: id)
      }
    }
  }

  private func nativeAppImageAsset(_ id: String) throws -> Asset {
    guard let image = try? asset(id), image.mode == "included", image.path.hasPrefix("assets/"),
      image.mediaType.hasPrefix("image/")
    else {
      throw SevraError("app_image", "Bind an image included in this workbook.")
    }
    return image
  }

  /// Installs code without evaluating it. Tables and space are captured in one existing transaction.
  @discardableResult public func installNativeApp(
    _ package: NativeAppPackage, spaceID: String = identifier(), expectedVersion: Int? = nil,
    actions: Value? = nil, token: String = identifier(), cancellation: Cancellation = .init()
  ) throws -> Space {
    try require(
      package.excelBehavior == nil, "excel_scope",
      "This app includes workbook behavior. Open its portable Sevra workbook, or rebuild from its Excel original so the source and results can be checked."
    )
    return try synchronized {
      try require(
        try spaceIfPresent(spaceID)?.definition.app?.excelBehavior == nil,
        "excel_scope",
        "Rebuild this workspace from Import details so its calculation rules and original-result checks stay together."
      )
      _ = try nativeAppImageTitles(package)
      return try installNativeAppContents(
        package, spaceID: spaceID, expectedVersion: expectedVersion, actions: actions,
        token: token, cancellation: cancellation)
    }
  }

  /// Shared trusted storage for ordinary installs and disposable checks. Real Excel publication has its own original-comparison transaction.
  @discardableResult package func installNativeAppContents(
    _ package: NativeAppPackage, spaceID: String = identifier(), expectedVersion: Int? = nil,
    actions: Value? = nil, token: String = identifier(), cancellation: Cancellation = .init()
  ) throws -> Space {
    try package.validate()
    if let actions {
      try require(
        actions.array.count <= 64 && (try actions.json().utf8.count) <= 32_000, "app_check",
        "An app declares at most 64 actions.")
    }
    let result = try mutation(
      "install_native_app", token: token,
      request: .object([
        "package": try encoded(package), "spaceID": .string(spaceID),
        "expectedVersion": expectedVersion.map { .number(Double($0)) } ?? .null,
        "actions": actions ?? .null,
      ]), cancellation: cancellation,
      actor: ChangeAttribution.actor ?? .programmatic("Sevra.nativeApp.install")
    ) {
      try insertNativeApp(
        package, spaceID: spaceID, expectedVersion: expectedVersion, actions: actions)
      return try encoded(space(spaceID))
    }
    return try JSONDecoder().decode(Space.self, from: Data(result.json().utf8))
  }

  /// Shared publication inside an existing captured transaction.
  func insertNativeApp(
    _ package: NativeAppPackage, spaceID: String, expectedVersion: Int?, actions: Value? = nil
  ) throws {
    try package.validate()
    let current = try spaceIfPresent(spaceID)
    try checkSpaceBase(current, expectedVersion: expectedVersion)
    try require(
      current == nil || current?.definition.app != nil, "app_package",
      "Choose an app space to update.")
    var installed = package
    for alias in package.datasets.keys.sorted() {
      var binding = package.datasets[alias]!
      if binding.datasetID == nil {
        binding.datasetID = current?.definition.app?.datasets[alias]?.datasetID
      }
      if let id = binding.datasetID {
        let existing = try dataset(id)
        try require(
          !existing.archived && existing.columns == binding.columns,
          "app_schema", "The bound table does not match the app's declared columns.")
      } else {
        let source = try insertItem(
          category: "source", kind: "observation", title: package.name + ": " + binding.title,
          text: "An empty table created while installing this app.",
          data: .object(["appDigest": .string(package.digest)]),
          meaning: "actual", status: "accepted", scenario: "actual", inputs: [],
          transformation: "native-app-table-v1")
        let id = identifier()
        try insertDataset(
          id: id, title: binding.title, columns: binding.columns, rows: [],
          sourceID: source, inputs: [source], meaning: "actual")
        binding.datasetID = id
      }
      installed.datasets[alias] = binding
    }
    var definition = SpaceDefinition(components: [])
    definition.app = installed
    definition.actions = actions
    try publishSpace(id: spaceID, title: package.name, definition: definition, current: current)
  }

  func validateNativeApp(_ app: NativeAppPackage) throws {
    try app.validate()
    for binding in app.datasets.values {
      guard let id = binding.datasetID else {
        throw SevraError("app_schema", "Install the app to bind its tables.")
      }
      _ = try dataset(id)
    }
  }

  public func nativeAppDraft(_ access: NativeAppAccess) throws -> Value {
    try synchronized {
      try access.authorized(self) {
        let key = "native-app-draft:" + access.spaceID + ":" + access.package.digest
        let text = try db.scalar("SELECT value FROM meta WHERE key=?", [.string(key)]).string
        return try text.map(Value.parse) ?? .object([:])
      }
    }
  }
  public func saveNativeAppDraft(_ access: NativeAppAccess, values: Value) throws {
    try require(
      values.object.count <= 256 && values.json().utf8.count <= 65_536,
      "app_draft", "App drafts are limited to 256 values and 64 KiB.")
    try presentationMutation {
      try access.authorized(self, allowRevokedDraft: true) {
        let key = "native-app-draft:" + access.spaceID + ":" + access.package.digest
        try db.execute(
          "INSERT INTO meta(key,value) VALUES(?,?) ON CONFLICT(key) DO UPDATE SET value=excluded.value",
          [.string(key), .string(try values.json())])
      }
    }
  }
}
