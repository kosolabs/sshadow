import CoreKit
import SwiftData
import SwiftUI

struct EventLogView: View {
    @Environment(WindowActivationTracker.self) private var activation

    @State private var filter = EventFilter()
    @State private var search = ""
    @State private var clearCount = 0

    var body: some View {
        EventLogList(filter: $filter, search: search, clearCount: $clearCount)
            // @Query can miss Events.clear()'s batch delete, so start a new one.
            .id(clearCount)
            .navigationTitle("Event Log")
            .searchable(text: $search, prompt: "Search")
            .frame(minWidth: 480, minHeight: 320)
            .onAppear { activation.retain() }
            .onDisappear { activation.release() }
    }
}

private struct EventLogList: View {
    private static let maxShown = 10_000

    private static var anyEvent: FetchDescriptor<EventModel> {
        var descriptor = FetchDescriptor<EventModel>()
        descriptor.fetchLimit = 1
        return descriptor
    }

    @Environment(Events<ContinuousClock>.self) private var events
    @Environment(\.modelContext) private var modelContext

    @Query private var anyEvent: [EventModel]
    @Query private var visibleEvents: [EventModel]

    @Binding private var filter: EventFilter
    @Binding private var clearCount: Int
    private let search: String
    @State private var selection = Set<EventModel.ID>()
    @State private var total: Int?

    init(filter: Binding<EventFilter>, search: String, clearCount: Binding<Int>) {
        _filter = filter
        _clearCount = clearCount
        self.search = search
        _anyEvent = Query(Self.anyEvent)
        var shown = filter.wrappedValue.descriptor(matching: search)
        shown.fetchLimit = Self.maxShown
        _visibleEvents = Query(shown)
    }

    private struct TotalKey: Hashable {
        let filter: EventFilter
        let search: String
        let newest: EventModel.ID?
        let shown: Int
    }

    private var totalKey: TotalKey {
        TotalKey(
            filter: filter,
            search: search,
            newest: visibleEvents.first?.id,
            shown: visibleEvents.count
        )
    }

    private var subtitle: Text {
        guard let total, total > 0 else { return Text(verbatim: "") }
        guard total > visibleEvents.count else { return Text("\(total) events") }
        return Text("Newest \(visibleEvents.count) of \(total) events")
    }

    var body: some View {
        Group {
            if anyEvent.isEmpty {
                ContentUnavailableView(
                    "No Events",
                    systemImage: "list.bullet.rectangle",
                    description: Text(
                        "Events will appear here as they happen."
                    )
                )
            } else if visibleEvents.isEmpty, !search.isEmpty {
                ContentUnavailableView.search(text: search)
            } else if visibleEvents.isEmpty {
                ContentUnavailableView(
                    "No Matching Events",
                    systemImage: "line.3.horizontal.decrease.circle",
                    description: Text(
                        "Change the filter to show more events."
                    )
                )
            } else {
                List(selection: $selection) {
                    ForEach(visibleEvents) { model in
                        EventLogRow(event: Event(from: model))
                    }
                }
                .contextMenu(forSelectionType: EventModel.ID.self) { ids in
                    Button("Copy") {
                        NSPasteboard.general.copy(logLines(for: ids))
                    }
                    .disabled(ids.isEmpty)
                }
                .onCopyCommand {
                    [NSItemProvider(object: logLines(for: copied) as NSString)]
                }
            }
        }
        .navigationSubtitle(subtitle)
        .task(id: totalKey) {
            total = try? modelContext.fetchCount(
                filter.descriptor(matching: search)
            )
        }
        .toolbar {
            Menu {
                Section("Levels") {
                    ForEach(Event.Level.allCases.reversed(), id: \.self) {
                        level in
                        Toggle(isOn: shows(level)) { Text(level.title) }
                    }
                }
                Section("Categories") {
                    ForEach(Event.Category.allCases, id: \.self) { category in
                        Toggle(isOn: shows(category)) { Text(category.title) }
                    }
                }
            } label: {
                Label("Filter", systemImage: "line.3.horizontal.decrease")
            }
            .help("Choose which events to show")

            Button {
                if selection.isEmpty {
                    selection = Set(visibleEvents.map(\.id))
                } else {
                    selection.removeAll()
                }
            } label: {
                if selection.isEmpty {
                    Label("Select All", systemImage: "checklist")
                } else {
                    Label("Select None", systemImage: "checklist.unchecked")
                }
            }
            .help(selection.isEmpty ? "Select all events shown" : "Deselect all events")
            .keyboardShortcut("a", modifiers: .command)
            .disabled(visibleEvents.isEmpty)

            Button {
                NSPasteboard.general.copy(logLines(for: copied))
            } label: {
                Label("Copy", systemImage: "doc.on.doc")
            }
            .help(
                selection.isEmpty
                    ? "Copy all events shown to the clipboard"
                    : "Copy the selected events to the clipboard"
            )
            .disabled(visibleEvents.isEmpty)

            Button {
                events.clear()
                clearCount += 1
            } label: {
                Label("Clear", systemImage: "trash")
            }
            .help("Clear the event log")
            .disabled(anyEvent.isEmpty)
        }
    }

    private func shows(_ level: Event.Level) -> Binding<Bool> {
        Binding(
            get: { !filter.hiddenLevels.contains(level) },
            set: { shown in
                if shown {
                    filter.hiddenLevels.remove(level)
                } else {
                    filter.hiddenLevels.insert(level)
                }
            }
        )
    }

    private func shows(_ category: Event.Category) -> Binding<Bool> {
        Binding(
            get: { !filter.hiddenCategories.contains(category) },
            set: { shown in
                if shown {
                    filter.hiddenCategories.remove(category)
                } else {
                    filter.hiddenCategories.insert(category)
                }
            }
        )
    }

    private var copied: Set<EventModel.ID> {
        selection.isEmpty ? Set(visibleEvents.map(\.id)) : selection
    }

    private func logLines(for ids: Set<EventModel.ID>) -> String {
        visibleEvents
            .reversed()
            .filter { ids.contains($0.id) }
            .map { Event(from: $0).logLine }
            .joined(separator: "\n")
    }
}
