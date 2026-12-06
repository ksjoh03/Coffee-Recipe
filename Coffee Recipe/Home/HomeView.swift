//
//  HomeView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/20/25.
//

import SwiftUI
import SwiftData

struct HomeView: View {

    @Environment(CoffeeModel.self) private var model

    var body: some View {
        // An import or merge rebuilds Home, so it never reads deleted items.
        // The navigation stack stays outside the rebuild: on iOS 18, replacing it
        // while another tab is showing crashes when you come back to Home.
        NavigationStack {
            HomeContent()
                .id(model.dataGeneration)
        }
    }
}

private struct HomeContent: View {

    @Environment(CoffeeModel.self) private var model

    @Query(sort: \Bean.createdAt, order: .reverse) private var allBeans: [Bean]

    @State private var search = ""
    @State private var beanEditor: EditTarget<Bean>?
    @State private var openBean: OpenBean?
    @State private var showImport = false
    @State private var width: CGFloat = 390

    /// A bean being opened, with the mode it opens in.
    private struct OpenBean: Identifiable {
        let bean: Bean
        let mode: BrewMode
        var id: UUID { bean.uuid }
    }

    var body: some View {
        let beans = allBeans.filter(\.isAlive).sorted(by: Bean.homeOrder)
        let shown = beans.filter { $0.matches(search: search) }

        // The scroll view is always the root, even when empty, so the bars don't
        // jump when beans arrive after launch (for example from iCloud).
        ScrollView {
            if !shown.isEmpty {
                let grid = BeanGrid(width: width)
                LazyVGrid(
                    columns: Array(repeating: GridItem(.fixed(grid.cardSize), spacing: BeanGrid.spacing), count: grid.columns),
                    spacing: BeanGrid.spacing
                ) {
                    ForEach(shown) { bean in
                        card(bean, size: grid.cardSize)
                    }
                }
                .padding(.horizontal, BeanGrid.margin)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        }
        .scrollDismissesKeyboard(.immediately)
        // An empty scroll view has no width, so fill the screen for the messages below.
        // minWidth 0 makes the width the screen's, never the grid's: otherwise, after the
        // screen narrows (rotating, or closing an iPhone Duo), the old wider grid kept itself.
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)
        .overlay {
            if beans.isEmpty {
                emptyState
            } else if shown.isEmpty {
                ContentUnavailableView {
                    Label("No beans match \u{201C}\(search.trimmingCharacters(in: .whitespaces))\u{201D}", systemImage: "magnifyingglass")
                } description: {
                    Text("Try a bean or roastery name.")
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        // Measured here, not with a GeometryReader around the scroll view, so the bars still track scrolling.
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .navigationTitle("Beans")
        // Inline: with the search bar always showing, iOS starts the large title collapsed anyway.
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    beanEditor = EditTarget(item: nil)
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add bean")
            }
        }
        // Always attached, so the bar doesn't jump in when the first bean is added.
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search beans or roasteries")
        .sheet(item: $openBean) { item in
            RecipeView(bean: item.bean, startMode: item.mode)
                .saveErrorAlert()
        }
        .sheet(item: $beanEditor) { target in
            EditBeanView(bean: target.item)
                .presentationDetents([.fraction(0.75), .large])
                .saveErrorAlert()
        }
        .backupImport(isPresented: $showImport)
        #if DEBUG
        .onAppear {
            SpeedLog.reportLaunchOnce()
            SpeedLog.end("Open Home tab")
        }
        #endif
    }

    private func card(_ bean: Bean, size: CGFloat) -> some View {
        BeanCardView(
            size: size,
            color: Color(bean.colorName),
            name: bean.name,
            roastery: bean.roasteryName,
            roastAge: bean.roastAgeText(),
            isPinned: bean.isPinned
        )
        .onTapGesture {
            #if DEBUG
            SpeedLog.start("Open a bean's recipe")
            #endif
            openBean = OpenBean(bean: bean, mode: model.startMode(for: bean))
        }
        .contextMenu {
            Button {
                model.setPinned(bean, !bean.isPinned)
            } label: {
                Label(bean.isPinned ? "Unpin" : "Pin to Top", systemImage: bean.isPinned ? "pin.slash" : "pin")
            }
            Button {
                beanEditor = EditTarget(item: bean)
            } label: {
                Label("Edit Bean", systemImage: "pencil")
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Add your first bean", systemImage: "cup.and.saucer")
        } description: {
            if model.syncStatus == .on {
                Text("Save a recipe for each coffee you brew. Your beans from other devices may take a minute to appear.")
            } else {
                Text("Save a recipe for each coffee you brew.")
            }
        } actions: {
            Button("Add a Bean") {
                beanEditor = EditTarget(item: nil)
            }
            .buttonStyle(.action())

            Button("Import Backup") {
                showImport = true
            }
        }
    }
}

/// Columns and card size for the bean grid. Phones get two columns;
/// wider screens, such as an open iPhone Duo or an iPad, fit more cards of about the same size.
struct BeanGrid {
    let columns: Int
    let cardSize: CGFloat

    /// The smallest card before a column is dropped, in points.
    static let minimumCardSize: CGFloat = 160
    /// Space between cards, and from the screen edges.
    static let spacing: CGFloat = 16
    static let margin: CGFloat = 20

    init(width: CGFloat) {
        let available = max(width - 2 * Self.margin, 0)
        columns = max(2, Int((available + Self.spacing) / (Self.minimumCardSize + Self.spacing)))
        cardSize = max((available - Self.spacing * CGFloat(columns - 1)) / CGFloat(columns), 0)
    }
}

/// Shown inside a bean when a mode is missing a grinder or a machine or dripper.
/// Grinders are shared, so drip only asks for a dripper once espresso has a grinder.
struct EquipmentSetupView: View {

    @Environment(CoffeeModel.self) private var model

    let mode: BrewMode
    let needsGrinder: Bool
    let needsTool: Bool
    /// The grinder this mode will use when it doesn't need a new one.
    var existingGrinder: String? = nil

    @State private var grinder = ""
    @State private var tool = ""

    private var title: String {
        switch (needsGrinder, needsTool) {
        case (true, true): return "Add your grinder and \(mode.toolFullName)"
        case (true, false): return "Add your grinder"
        default: return "Add your \(mode.toolFullName)"
        }
    }

    private var detail: String {
        if !needsGrinder, let existingGrinder {
            return "You only need to do this once. Every bean uses it, with your \(existingGrinder) grinder."
        }
        return needsTool && needsGrinder
            ? "You only need to do this once. Every bean uses them, and espresso and drip share your grinders."
            : "You only need to do this once. Espresso and drip share your grinders."
    }

    private var canSave: Bool {
        (!needsGrinder || !TextHelper.isBlank(grinder)) && (!needsTool || !TextHelper.isBlank(tool))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.primary)
                .padding(.bottom, 4)

            Text(detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.bottom, 16)

            if needsGrinder {
                TextField("Grinder Name", text: $grinder)
                    .textBox()
                    .onChange(of: grinder) { _, newValue in
                        grinder = TextHelper.limitChars(newValue, limit: 60)
                    }
                    .padding(.bottom, 15)
            }

            if needsTool {
                TextField("\(mode.toolNoun.capitalized) Name", text: $tool)
                    .textBox()
                    .onChange(of: tool) { _, newValue in
                        tool = TextHelper.limitChars(newValue, limit: 60)
                    }
                    .padding(.bottom, 15)
            }

            Button {
                if model.addFirstEquipment(grinder: needsGrinder ? grinder : "", tool: needsTool ? tool : "", mode: mode) {
                    grinder = ""
                    tool = ""
                }
            } label: {
                Text("Save")
            }
            .buttonStyle(.action())
            .disabled(!canSave)
        }
    }
}

#if DEBUG
#Preview {
    HomeView()
        .previewEnvironment()
}
#endif
