import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: Store
    @State private var path: [UUID] = []
    @State private var naming = false
    @State private var nameText = ""
    @State private var renamingID: UUID?
    @State private var deletingID: UUID?

    var body: some View {
        NavigationStack(path: $path) {
            List {
                ForEach(store.lists) { list in
                    NavigationLink(value: list.id) {
                        HStack {
                            Text(list.name)
                            Spacer()
                            let left = list.items.filter { !$0.done }.count
                            if left > 0 {
                                Text("\(left)").foregroundStyle(.secondary)
                            }
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) { deletingID = list.id } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        Button { nameText = list.name; renamingID = list.id } label: {
                            Label("Rename", systemImage: "pencil")
                        }
                        .tint(.gray)
                    }
                }
                .onMove { from, to in store.moveLists(from: from, to: to) }
            }
            .listStyle(.plain)
            .navigationTitle("Lists")
            .navigationDestination(for: UUID.self) { id in ListView(listID: id) }
            .toolbar {
                Button { nameText = ""; naming = true } label: { Image(systemName: "plus") }
            }
            .alert("New list", isPresented: $naming) {
                TextField("Name", text: $nameText)
                Button("Add") { if let id = store.addList(nameText) { path = [id] } }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Rename", isPresented: isPresent($renamingID)) {
                TextField("Name", text: $nameText)
                Button("Save") { if let id = renamingID { store.renameList(id, to: nameText) } }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog("Delete list?", isPresented: isPresent($deletingID), titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    if let id = deletingID { withAnimation { store.deleteList(id) } }
                }
            }
        }
        .onAppear {
            // Open straight into the list you were last on.
            if path.isEmpty, let id = store.lastOpened, store.lists.contains(where: { $0.id == id }) {
                path = [id]
            }
        }
        .onChange(of: path) { _, newPath in
            store.lastOpened = newPath.last
        }
    }
}

struct ListView: View {
    let listID: UUID
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var confetti: Confetti
    @State private var draft = ""
    @FocusState private var typing: Bool
    @State private var lingering: Set<UUID> = []
    @State private var editingID: UUID?
    @State private var editText = ""

    private var list: ChoreList? { store.lists.first { $0.id == listID } }

    var body: some View {
        let items = list?.items ?? []
        let active = items.filter { !$0.done || lingering.contains($0.id) }
        let done = items.filter { $0.done && !lingering.contains($0.id) }

        List {
            HStack(spacing: 12) {
                Image(systemName: "plus")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .frame(width: 26)
                TextField("Add", text: $draft)
                    .focused($typing)
                    .submitLabel(.return)
                    .onSubmit(add)
            }
            .listRowSeparator(.hidden)

            ForEach(active) { item in row(item) }
                .onMove { from, to in
                    store.moveActive(listID, from: from, to: to, showing: lingering)
                }

            if !done.isEmpty {
                Section {
                    ForEach(done) { item in row(item) }
                } header: {
                    HStack {
                        Text("Done · \(done.count)")
                        Spacer()
                        Menu {
                            Button {
                                withAnimation { store.uncheckAll(listID) }
                            } label: {
                                Label("Uncheck all", systemImage: "arrow.uturn.backward")
                            }
                            Button(role: .destructive) {
                                withAnimation { store.removeDone(listID) }
                            } label: {
                                Label("Remove done", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle").font(.body)
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle(list?.name ?? "")
        .alert("Edit", isPresented: isPresent($editingID)) {
            TextField("Item", text: $editText)
            Button("Save") { if let id = editingID { store.renameItem(listID, id, to: editText) } }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func row(_ item: Item) -> some View {
        HStack(spacing: 12) {
            Image(systemName: item.done ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(item.done ? Color.green : Color.secondary)
                .frame(width: 26)
            Text(item.title)
                .strikethrough(item.done)
                .foregroundStyle(item.done ? Color.secondary : Color.primary)
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .onTapGesture(coordinateSpace: .global) { point in toggle(item, at: point) }
        .swipeActions {
            Button(role: .destructive) {
                withAnimation { store.deleteItem(listID, item.id) }
            } label: {
                Label("Delete", systemImage: "trash")
            }
            Button { editText = item.title; editingID = item.id } label: {
                Label("Edit", systemImage: "pencil")
            }
            .tint(.gray)
        }
    }

    private func add() {
        let title = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { typing = false; return }
        withAnimation { store.addItem(listID, title) }
        draft = ""
        // Keep the keyboard up so you can type the next one right away.
        DispatchQueue.main.async { typing = true }
    }

    private func toggle(_ item: Item, at point: CGPoint) {
        if item.done {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation { store.setDone(listID, item.id, false) }
            return
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        confetti.burst(at: point)
        // Strike it where it is first, then let it drop to Done.
        lingering.insert(item.id)
        withAnimation(.easeOut(duration: 0.2)) { store.setDone(listID, item.id, true) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            withAnimation {
                _ = lingering.remove(item.id)
                store.sendToEnd(listID, item.id)
            }
        }
    }
}
