import SwiftUI

struct Item: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var done = false
}

struct ChoreList: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var items: [Item] = []
}

/// Everything is saved to Files app > On My iPhone > Chores > Chores.json
/// The version before the last change is kept in Chores.backup.json.
final class Store: ObservableObject {
    @Published var lists: [ChoreList] { didSet { save() } }
    @Published var lastOpened: UUID? { didSet { save() } }

    private struct Saved: Codable {
        var lists: [ChoreList]
        var lastOpened: UUID?
    }

    private let fileURL: URL
    private let backupURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let file = docs.appendingPathComponent("Chores.json")
        let backup = docs.appendingPathComponent("Chores.backup.json")
        fileURL = file
        backupURL = backup
        if let saved = Store.load(file) ?? Store.load(backup) {
            _lists = Published(initialValue: saved.lists)
            _lastOpened = Published(initialValue: saved.lastOpened)
        } else {
            let first = ChoreList(name: "Chores")
            _lists = Published(initialValue: [first])
            _lastOpened = Published(initialValue: first.id)
        }
    }

    private static func load(_ url: URL) -> Saved? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Saved.self, from: data)
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(Saved(lists: lists, lastOpened: lastOpened)) else { return }
        if let old = try? Data(contentsOf: fileURL), old != data {
            try? old.write(to: backupURL, options: .atomic)
        }
        try? data.write(to: fileURL, options: .atomic)
    }

    private func edit(_ listID: UUID, _ change: (inout ChoreList) -> Void) {
        guard let i = lists.firstIndex(where: { $0.id == listID }) else { return }
        change(&lists[i])
    }

    private func clean(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: lists

    func addList(_ name: String) -> UUID? {
        let name = clean(name)
        guard !name.isEmpty else { return nil }
        let list = ChoreList(name: name)
        lists.append(list)
        return list.id
    }

    func renameList(_ id: UUID, to name: String) {
        let name = clean(name)
        guard !name.isEmpty else { return }
        edit(id) { list in list.name = name }
    }

    func deleteList(_ id: UUID) {
        lists.removeAll { list in list.id == id }
    }

    func moveLists(from: IndexSet, to: Int) {
        lists.move(fromOffsets: from, toOffset: to)
    }

    // MARK: items

    func addItem(_ listID: UUID, _ title: String) {
        let title = clean(title)
        guard !title.isEmpty else { return }
        edit(listID) { list in list.items.append(Item(title: title)) }
    }

    func renameItem(_ listID: UUID, _ itemID: UUID, to title: String) {
        let title = clean(title)
        guard !title.isEmpty else { return }
        edit(listID) { list in
            guard let i = list.items.firstIndex(where: { $0.id == itemID }) else { return }
            list.items[i].title = title
        }
    }

    func setDone(_ listID: UUID, _ itemID: UUID, _ done: Bool) {
        edit(listID) { list in
            guard let i = list.items.firstIndex(where: { $0.id == itemID }) else { return }
            list.items[i].done = done
        }
    }

    /// Checked items drop to the bottom, in the order they were checked.
    func sendToEnd(_ listID: UUID, _ itemID: UUID) {
        edit(listID) { list in
            guard let i = list.items.firstIndex(where: { $0.id == itemID }), list.items[i].done else { return }
            let item = list.items.remove(at: i)
            list.items.append(item)
        }
    }

    func deleteItem(_ listID: UUID, _ itemID: UUID) {
        edit(listID) { list in list.items.removeAll { item in item.id == itemID } }
    }

    func moveActive(_ listID: UUID, from: IndexSet, to: Int, showing lingering: Set<UUID>) {
        edit(listID) { list in
            var shown = list.items.filter { !$0.done || lingering.contains($0.id) }
            let rest = list.items.filter { $0.done && !lingering.contains($0.id) }
            shown.move(fromOffsets: from, toOffset: to)
            list.items = shown + rest
        }
    }

    func uncheckAll(_ listID: UUID) {
        edit(listID) { list in
            for i in list.items.indices { list.items[i].done = false }
        }
    }

    func removeDone(_ listID: UUID) {
        edit(listID) { list in list.items.removeAll { item in item.done } }
    }
}
