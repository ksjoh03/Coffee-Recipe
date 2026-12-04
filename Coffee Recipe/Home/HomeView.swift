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
        // A new mode loads a new set of grinders, tools, and roasteries.
        // An import or merge rebuilds it too, so it never reads deleted items.
        HomeContent(mode: model.currentMode)
            .id("\(model.currentMode.rawValue)-\(model.dataGeneration)")
    }
}

private struct HomeContent: View {

    @Environment(CoffeeModel.self) private var model

    let mode: BrewMode

    @Query private var grinders: [Grinder]
    @Query private var tools: [Tool]
    @Query private var roasteries: [Roastery]

    @State private var showRoasteries = false
    @State private var roasteryEditor: EditTarget<Roastery>?
    @State private var beanEditor: EditTarget<Bean>?
    @State private var selectedBean: Bean?

    init(mode: BrewMode) {
        self.mode = mode
        let raw = mode.rawValue
        _grinders = Query(filter: #Predicate<Grinder> { $0.modeRaw == raw }, sort: \Grinder.name)
        _tools = Query(filter: #Predicate<Tool> { $0.modeRaw == raw }, sort: \Tool.name)
        _roasteries = Query(filter: #Predicate<Roastery> { $0.modeRaw == raw }, sort: \Roastery.name)
    }

    var body: some View {
        let currentRoastery = model.current(.roastery, in: roasteries)

        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: 0) {
                if grinders.isEmpty || tools.isEmpty {
                    OnboardingView()
                }
                else if let roastery = currentRoastery {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .bottom) {
                            Text(roastery.name)
                                .font(.screenHeading)
                                .foregroundStyle(.primary)
                                .onTapGesture {
                                    showRoasteries = true
                                }

                            Spacer()

                            Button {
                                beanEditor = EditTarget(item: nil)
                            } label: {
                                Image("Plus")
                                    .padding(.bottom, 8)
                            }
                            .accessibilityLabel("Add bean")
                        }

                        Text("Tap to change roastery")
                            .font(.regularText)
                            .foregroundStyle(Color.hintGray)
                            .padding(.bottom, 15)

                        Text("\(mode.title) Mode")
                            .font(.smallHeading)
                            .foregroundStyle(Color.hintGray)
                    }
                    .padding(30)

                    let grid = BeanGrid(width: proxy.size.width)
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: Array(repeating: GridItem(), count: grid.columns), spacing: 30) {
                            ForEach(roastery.sortedBeans) { bean in
                                BeanCardView(
                                    size: grid.cardSize,
                                    color: Color(bean.colorName),
                                    name: bean.name,
                                    roastAge: bean.roastAgeText()
                                )
                                .onTapGesture {
                                    #if DEBUG
                                    SpeedLog.start("Open a bean's recipe")
                                    #endif
                                    selectedBean = bean
                                }
                                .onLongPressGesture {
                                    beanEditor = EditTarget(item: bean)
                                }
                            }
                        }
                    }
                    .padding(.leading, 30)
                }
                else {
                    // No roastery yet
                    VStack(alignment: .center) {
                        Spacer()
                        HStack {
                            Spacer()
                            Button("Tap to add a new roastery") {
                                roasteryEditor = EditTarget(item: nil)
                            }
                            .buttonStyle(.bordered)
                            .buttonBorderShape(.roundedRectangle(radius: 20))
                            .foregroundStyle(.primary)
                            Spacer()
                        }
                        Spacer()
                    }
                }
            }
            .sheet(isPresented: $showRoasteries) {
                RoasteryView(mode: mode)
                    .saveErrorAlert()
            }
            .sheet(item: $selectedBean) { bean in
                RecipeView(bean: bean, mode: mode)
                    .saveErrorAlert()
            }
            .sheet(item: $roasteryEditor) { _ in
                EditNameView(
                    title: "Add Roastery",
                    placeholder: "Roastery name",
                    initialName: "",
                    limit: 34,
                    duplicateMessage: "You already have a roastery with this name. Please choose a different name.",
                    isDuplicate: { model.isNameTaken($0, in: roasteries) },
                    onSave: { model.addRoastery(named: $0) }
                )
                .presentationDetents([.fraction(0.2)])
                .saveErrorAlert()
            }
            .sheet(item: $beanEditor) { target in
                if let roastery = currentRoastery {
                    EditBeanView(roastery: roastery, bean: target.item)
                        .presentationDetents([.fraction(0.6), .large])
                        .saveErrorAlert()
                }
            }
        }
        #if DEBUG
        .onAppear {
            SpeedLog.reportLaunchOnce()
            SpeedLog.end("Open Home tab")
        }
        #endif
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

/// Shown until the current mode has a grinder and a tool.
private struct OnboardingView: View {

    @Environment(CoffeeModel.self) private var model

    @State private var grinder = ""
    @State private var tool = ""
    @State private var showImport = false

    var body: some View {
        @Bindable var model = model

        VStack(alignment: .leading, spacing: 0) {
            Spacer()

            Text("Add a grinder and tool to get started")
                .font(.screenHeading)
                .foregroundStyle(Color.hintGray)
                .padding(.bottom, 20)

            Picker("Extraction mode", selection: $model.currentMode) {
                ForEach(BrewMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding(.bottom, 15)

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
                    if model.addFirstEquipment(grinder: grinder, tool: tool) {
                        grinder = ""
                        tool = ""
                    }
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 20))
                .disabled(TextHelper.isBlank(grinder) || TextHelper.isBlank(tool))
                Spacer()
            }
            .padding(.bottom, 30)

            HStack {
                Spacer()
                VStack(spacing: 8) {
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
                }
                Spacer()
            }

            Spacer()
        }
        .padding(30)
        .backupImport(isPresented: $showImport)
    }
}

#if DEBUG
#Preview {
    HomeView()
        .previewEnvironment()
}
#endif
