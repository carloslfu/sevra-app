import SevraAppUI
import SevraCore
import SevraAutomationUI
import SwiftUI

extension WorkspaceState {
  var usableExcelImports: [Value] {
    excelImports.filter { ["ready", "tables"].contains($0["state"].text) }
  }
  var unfinishedExcelImports: [Value] {
    excelImports.filter { !["ready", "tables"].contains($0["state"].text) }
  }
  var hasHomeAttention: Bool {
    chatApproval != nil || pendingReview?.items.isEmpty == false || !pendingWorkflows.isEmpty
      || !pendingExtractions.isEmpty || !unfinishedExcelImports.isEmpty || hasAutomationProblem
  }
  /// An automation of this workbook could not run when last tried. Without this the section
  /// that shows it stayed hidden unless something else also needed attention.
  var hasAutomationProblem: Bool {
    guard let book = workbook?.id else { return false }
    let owner = automation.controller
    return owner.grants.contains { $0.workbookID == book && owner.problems[$0.id] != nil }
  }
  var continueSpace: Space? {
    let home = spaces.first { $0.id == "home" }
    func embedded(_ components: [Component]) -> [String] {
      components.flatMap { ($0.spaceID.map { [$0] } ?? []) + embedded($0.children ?? []) }
    }
    let shown = Set(embedded(home?.definition.components ?? []))
    return spaceNavigation.state.recent.compactMap { id in
      spaces.first { $0.id == id && !shown.contains(id) }
    }.first ?? spaces.first { $0.id != "home" && !shown.contains($0.id) }
  }
  var hasContinueWork: Bool {
    continueSpace != nil || !homeDocuments.isEmpty
      || !usableExcelImports.isEmpty
  }
  func focusHomeChat(_ text: String? = nil) {
    focus = false
    if prompt.isEmpty, let text { prompt = text }
    composerFocusRequest = UUID()
  }
  func homeShowsApp(_ id: String) -> Bool {
    func includes(_ components: [Component]) -> Bool {
      components.contains { $0.spaceID == id || includes($0.children ?? []) }
    }
    return includes(spaces.first { $0.id == "home" }?.definition.components ?? [])
  }
  func showAppOnHome(_ app: Space) {
    guard !homeShowsApp(app.id), let home = spaces.first(where: { $0.id == "home" }) else { return }
    let component = Component(type: "app", title: app.title, spaceID: app.id)
    run("Updating Home") { book, _ in
      _ = try book.editSpace(
        "home", expectedVersion: home.version,
        edits: [.init(operation: "insert", at: "last", component: component)])
    }
  }
  func resetHome(_ home: Space) {
    run("Restoring Home") { book, _ in
      _ = try book.editSpace(
        "home", expectedVersion: home.version, edits: [.init(operation: "reset")])
    }
  }
}

struct HomeStartView: View {
  @ObservedObject var state: WorkspaceState
  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text(
        state.items.isEmpty && state.spaces.count <= 1
          ? "Start with your work" : "Make Home useful to you"
      )
      .readingFont(size: 26, weight: .medium).accessibilityAddTraits(.isHeader)
      Text(
        "Describe what you need to do, or add a spreadsheet or document. Your work stays in this workbook."
      )
      .foregroundStyle(.secondary).frame(maxWidth: 460, alignment: .leading)
      ViewThatFits(in: .horizontal) {
        HStack(spacing: 12) { actions }
        VStack(alignment: .leading, spacing: 12) { actions }
      }
    }.padding(.vertical, 20)
  }
  @ViewBuilder private var actions: some View {
    Button("Describe the work") { state.focusHomeChat() }.buttonStyle(.borderedProminent)
    Button("Add files…") { state.importPanel() }.disabled(state.busy)
  }
}

struct HomeContinueView: View {
  @ObservedObject var state: WorkspaceState
  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      if let space = state.continueSpace {
        HomeWorkRow(
          title: space.title,
          detail: state.spaceNavigation.state.recent.contains(space.id)
            ? "Last opened space" : "Saved space", symbol: "rectangle.split.2x2"
        ) {
          state.navigate(.space(space.id))
        }
      }
      ForEach(
        Array(state.usableExcelImports.prefix(2)), id: \.text
      ) { entry in
        HomeWorkRow(title: entry["title"].text, detail: "Excel workbook", symbol: "tablecells") {
          state.navigate(.excelImport(entry["id"].text))
        }
      }
      ForEach(state.homeDocuments) { item in
        HomeWorkRow(
          title: item.title, detail: item.assetID == nil ? "Recently saved" : "Recently included",
          symbol: item.assetID == nil ? "doc.text" : "doc"
        ) {
          state.navigate(.item(item.id))
        }
      }
    }
  }
}

/// Automations of this workbook that could not run when last tried. Such a failure saves no
/// run, so without this row only the automation's own page would say so.
struct HomeAutomationProblems: View {
  @ObservedObject var state: WorkspaceState
  @ObservedObject var owner: NativeAutomationController
  var body: some View {
    let book = state.workbook?.id
    ForEach(owner.grants.filter { $0.workbookID == book && owner.problems[$0.id] != nil }) { grant in
      HomeWorkRow(
        title: grant.title, detail: "Could not run. " + (owner.problems[grant.id] ?? ""),
        symbol: "exclamationmark.triangle"
      ) {
        state.navigate(.automations)
      }
    }
  }
}

struct HomeAttentionView: View {
  @ObservedObject var state: WorkspaceState
  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      if let approval = state.chatApproval {
        HomeWorkRow(
          title: approval.title, detail: "Review the exact change in chat", symbol: "bubble.left"
        ) {
          state.focusHomeChat()
        }
      }
      if let reviews = state.pendingReview, !reviews.items.isEmpty {
        HomeWorkRow(
          title: "Drafts to review", detail: "Review before accepting changes", symbol: "tray"
        ) {
          state.navigate(.reviews)
        }
      }
      HomeAutomationProblems(state: state, owner: state.automation.controller)
      ForEach(state.pendingWorkflows, id: \.text) { run in
        HomeWorkRow(
          title: run["title"].text,
          detail: run["state"].text == "needs_attention"
            ? "Needs your attention"
            : run["state"].text == "waiting_review"
              ? "Waiting for your input" : "Ready to continue",
          symbol: "arrow.triangle.branch"
        ) {
          state.navigate(.workflow(run["id"].text))
        }
      }
      if !state.pendingWorkflows.isEmpty {
        Button("All workflow runs") { state.navigate(.activity) }.buttonStyle(.link)
      }
      ForEach(
        Array(state.unfinishedExcelImports.prefix(3)), id: \.text
      ) { entry in
        HomeWorkRow(
          title: entry["title"].text, detail: "Continue Excel import", symbol: "tablecells"
        ) {
          state.navigate(.excelImport(entry["id"].text))
        }
      }
      if !state.pendingExtractions.isEmpty { WorkbookSection(type: "intake", state: state) }
    }
  }
}

struct HomeWorkRow: View {
  let title: String
  let detail: String
  let symbol: String
  let action: () -> Void
  var body: some View {
    Button(action: action) {
      HStack(alignment: .center, spacing: 12) {
        Image(systemName: symbol).foregroundStyle(.secondary).frame(width: 20)
        VStack(alignment: .leading, spacing: 3) {
          Text(title).lineLimit(2)
          Text(detail).readingFont(.caption).foregroundStyle(.secondary)
        }
        Spacer(minLength: 8)
        Image(systemName: "chevron.right").readingFont(.caption).foregroundStyle(.tertiary)
      }.multilineTextAlignment(.leading).padding(.vertical, 9).contentShape(Rectangle())
    }.buttonStyle(.plain)
  }
}

struct HomeAppView: View {
  let component: Component
  @ObservedObject var state: WorkspaceState
  var body: some View {
    if let app = state.spaces.first(where: {
      $0.id == component.spaceID && $0.definition.app != nil
    }),
      let book = state.workbook
    {
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          Text("Live · " + app.title).readingFont(.caption).foregroundStyle(.secondary)
          Spacer()
          Button("Open app") { state.navigate(.space(app.id)) }.buttonStyle(.link)
            .accessibilityLabel("Open " + app.title)
        }
        let session = state.nativeAppSession(app, book: book)
        if let viewID = component.viewID {
          if component.viewVersion == app.version {
            NativeAppDeclaredView(
              session: session, viewID: viewID, presetID: component.presentationID,
              datasetSnapshot: state.datasetSnapshot,
              presentationSnapshot: state.presentationSnapshot
            ) {
              state.navigate(.item($0))
            }.id(app.id + ":" + String(app.version) + ":" + viewID)
          } else {
            Label("This saved view belongs to another app version.", systemImage: "chart.bar.xaxis")
              .foregroundStyle(.secondary)
          }
        } else {
          NativeAppSpaceView(
            session: session, embedded: true, chooseTemplateURL: AppHost.templateURL
          ) { state.navigate(.item($0)) }
          .id(app.id + ":" + String(app.version))
          .frame(height: 420)
          .background(
            Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8)
          )
          .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.quaternary))
        }
      }
    } else {
      VStack(alignment: .leading, spacing: 8) {
        Text("This app is unavailable. Your other views and saved data are still accessible.")
          .foregroundStyle(.secondary)
        Button("Change this view in chat") {
          state.focusHomeChat("Replace the unavailable app view on Home: " + component.title)
        }
      }
    }
  }
}
