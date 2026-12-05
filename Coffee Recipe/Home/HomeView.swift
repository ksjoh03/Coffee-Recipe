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
        HomeContent()
            .id(model.dataGeneration)
    }
}

private struct HomeContent: View {

    @Environment(CoffeeModel.self) private var model

    @Query(sort: \Bean.createdAt, order: .reverse) private var allBeans: [Bean]

    @State private var search = ""
    @State private var beanEditor: EditTarget<Bean>?
    @State private var openBean: OpenBean?
    @State private var showImport = false
    @FocusState private var searchFocused: Bool

    /// A bean being opened, with the mode it opens in.
    private struct OpenBean: Identifiable {
        let bean: Bean
        let mode: BrewMode
        var id: UUID { bean.uuid }
    }

    var body: some View {
        let beans = allBeans.filter(\.isAlive).sorted(by: Bean.homeOrder)
        let shown = beans.filter { $0.matches(search: search) }

        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .bottom) {
                    Text("Beans")
                        .font(.screenHeading)
                        .foregroundStyle(.primary)

                    Spacer()

                    Button {
                        beanEditor = EditTarget(item: nil)
                    } label: {
                        Image("Plus")
                            .padding(.bottom, 8)
                    }
                    .accessibilityLabel("Add bean")
                }
                .padding(.horizontal, 30)
                .padding(.top, 30)
                .padding(.bottom, 15)

                if beans.isEmpty {
                    emptyState
                } else {
                    searchField
                        .padding(.horizontal, 30)
                        .padding(.bottom, 20)

                    if shown.isEmpty {
                        VStack {
                            Spacer()
                            Text("No beans match \u{201C}\(search.trimmingCharacters(in: .whitespaces))\u{201D}")
                                .font(.mainText)
                                .foregroundStyle(Color.hintGray)
                                .frame(maxWidth: .infinity)
                            Spacer()
                        }
                    } else {
                        let grid = BeanGrid(width: proxy.size.width)
                        ScrollView(showsIndicators: false) {
                            LazyVGrid(columns: Array(repeating: GridItem(), count: grid.columns), spacing: 30) {
                                ForEach(shown) { bean in
                                    card(bean, size: grid.cardSize)
                                }
                            }
                            .padding(.top, 5)
                            .padding(.bottom, 30)
                        }
                        .scrollDismissesKeyboard(.immediately)
                        .padding(.leading, 30)
                    }
                }
            }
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
        }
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
            searchFocused = false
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

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.hintGray)
                .accessibilityHidden(true)
            TextField("Search beans or roasteries", text: $search)
                .font(.mainText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($searchFocused)
                .accessibilityIdentifier("Search")
            if !search.isEmpty {
                Button {
                    search = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.hintGray)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(10)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color("Gray Text Box"))
        )
    }

    private var emptyState: some View {
        VStack(spacing: 15) {
            Spacer()
            Text("Add your first bean to get started")
                .font(.screenHeading)
                .foregroundStyle(Color.hintGray)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 10)

            Button("Add a Bean") {
                beanEditor = EditTarget(item: nil)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 20))

            Button("Import Backup") {
                showImport = true
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.roundedRectangle(radius: 20))

            if model.syncStatus == .on {
                Text("Your data from other devices may take a minute to appear.")
                    .font(.featuredText)
                    .foregroundStyle(Color.hintGray)
                    .multilineTextAlignment(.center)
            }
            Spacer()
        }
        .padding(.horizontal, 30)
    }
}

/// Columns and card size for the bean grid. Phones get two columns, as before;
/// wider screens, such as an open iPhone Duo or an iPad, fit more cards of about the same size.
struct BeanGrid {
    let columns: Int
    let cardSize: CGFloat

    /// The smallest card before a column is dropped, in points.
    static let minimumCardSize: CGFloat = 150

    init(width: CGFloat) {
        // Each column takes the card plus 30 points of space; the grid starts 30 points in.
        let available = max(width - 30, 0)
        columns = max(2, Int(available / (Self.minimumCardSize + 30)))
        cardSize = max(available / CGFloat(columns) - 30, 0)
    }
}

/// Shown inside a bean when a mode has no grinder or tool yet.
struct EquipmentSetupView: View {

    @Environment(CoffeeModel.self) private var model

    let mode: BrewMode

    @State private var grinder = ""
    @State private var tool = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Add your \(mode.title.lowercased()) grinder and tool")
                .font(.bigHeading)
                .foregroundStyle(.primary)
                .padding(.bottom, 8)

            Text("You only need to do this once for \(mode.title.lowercased()). Every bean uses them.")
                .font(.featuredText)
                .foregroundStyle(Color.hintGray)
                .padding(.bottom, 20)

            TextField("Grinder Name", text: $grinder)
                .textBox()
                .onChange(of: grinder) { _, newValue in
                    grinder = TextHelper.limitChars(newValue, limit: 60)
                }
                .padding(.bottom, 15)

            TextField("Tool Name", text: $tool)
                .textBox()
                .onChange(of: tool) { _, newValue in
                    tool = TextHelper.limitChars(newValue, limit: 60)
                }
                .padding(.bottom, 15)

            HStack {
                Spacer()
                Button("Go") {
                    if model.addFirstEquipment(grinder: grinder, tool: tool, mode: mode) {
                        grinder = ""
                        tool = ""
                    }
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 20))
                .disabled(TextHelper.isBlank(grinder) || TextHelper.isBlank(tool))
                Spacer()
            }

            Spacer()
        }
    }
}

#if DEBUG
#Preview {
    HomeView()
        .previewEnvironment()
}
#endif
