import SwiftUI

/// Main search screen — lets the user find food by text query, history, or barcode scan.
struct SearchView: View {
    private static let shortcutHeight: CGFloat = 36

    @State private var viewModel: SearchViewModel
    let userStore: UserStore
    let onSelect: (OFFProduct) -> Void
    let onSelectRecent: (FoodEntry) -> Void
    let onScan: () -> Void
    let onCreateFood: (String) -> Void
    let onFreeEntry: () -> Void
    let onSelectCustom: (UserStore.ProductOverride) -> Void
    let onPasteFoods: ([FoodEntry]) -> Void

    @State private var customFoods: [UserStore.ProductOverride] = []
    @State private var recentFoods: [FoodEntry] = []
    @State private var frequentFoods: [FoodEntry] = []
    @AppStorage("searchShowFrequent") private var showFrequent = false

    /// Creates the search view with its dependencies and navigation callbacks.
    init(store: OFFStore, userStore: UserStore, onSelect: @escaping (OFFProduct) -> Void, onSelectRecent: @escaping (FoodEntry) -> Void, onScan: @escaping () -> Void, onCreateFood: @escaping (String) -> Void, onFreeEntry: @escaping () -> Void, onSelectCustom: @escaping (UserStore.ProductOverride) -> Void, onPasteFoods: @escaping ([FoodEntry]) -> Void) {
        _viewModel = State(initialValue: SearchViewModel(store: store))
        self.userStore = userStore
        self.onSelect = onSelect
        self.onSelectRecent = onSelectRecent
        self.onScan = onScan
        self.onCreateFood = onCreateFood
        self.onFreeEntry = onFreeEntry
        self.onSelectCustom = onSelectCustom
        self.onPasteFoods = onPasteFoods
    }

    @FocusState private var isSearchFocused: Bool

    @State private var searchedHistory: [FoodEntry] = []
    @State private var pasteError: PastedFoodsError?

    /// Returns history entries — SQL-searched when a query is active, otherwise preloaded top 20.
    private var historyFoods: [FoodEntry] {
        if viewModel.query.count >= 2 { return searchedHistory }
        return showFrequent ? frequentFoods : recentFoods
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                shortcuts
                searchBar
            }
            .padding(.horizontal, Theme.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 20)

            ScrollView {
                VStack(spacing: 20) {
                    // MARK: - Historique
                    if !historyFoods.isEmpty {
                        VStack(spacing: 8) {
                            HStack {
                                Text("Historique")
                                    .font(.kcHeadline)
                                    .foregroundStyle(Color.kcEel)

                                Spacer()

                                Button {
                                    showFrequent.toggle()
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: showFrequent ? "flame.fill" : "clock")
                                            .font(.system(size: 11, weight: .semibold))
                                        Text(showFrequent ? "Les plus utilisés" : "Les plus récents")
                                            .font(.kcCaption)
                                    }
                                    .foregroundStyle(Color.kcWolf)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Color.kcSnow)
                                        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusM, style: .continuous))
                                        .shadow(color: Color.kcSwan, radius: 0, x: 0, y: 3)
                                }
                            }
                            .padding(.horizontal, 4)

                            LazyVStack(spacing: 0) {
                                ForEach(Array(historyFoods.enumerated()), id: \.element.id) { i, entry in
                                    if i > 0 {
                                        Rectangle()
                                            .fill(Color.kcPolar)
                                            .frame(height: 2)
                                            .padding(.leading, Theme.cardInnerPadding)
                                    }
                                    Button { onSelectRecent(entry) } label: {
                                        FoodRow(name: entry.name, brands: entry.brands, detail: "\(Int(entry.kcalPer100g * entry.grams / 100))", detailSuffix: "kcal / \(Int(entry.grams))g")
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .kcCard()
                        }
                    }

                    // MARK: - Mes aliments
                    if !customFoods.isEmpty {
                        VStack(spacing: 8) {
                            Text("Mes aliments")
                                .font(.kcHeadline)
                                .foregroundStyle(Color.kcEel)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 4)

                            LazyVStack(spacing: 0) {
                                ForEach(Array(customFoods.enumerated()), id: \.element.code) { i, custom in
                                    if i > 0 {
                                        Rectangle()
                                            .fill(Color.kcPolar)
                                            .frame(height: 2)
                                            .padding(.leading, Theme.cardInnerPadding)
                                    }
                                    Button { onSelectCustom(custom) } label: {
                                        FoodRow(name: custom.name ?? "", brands: nil, detail: "\(Int(custom.kcal))", detailSuffix: "kcal / 100g")
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .kcCard()
                        }
                    }

                    // MARK: - Tous les résultats
                    if viewModel.query.count >= 2 {
                        VStack(spacing: 8) {
                            Text("Tous les résultats")
                                .font(.kcHeadline)
                                .foregroundStyle(Color.kcEel)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 4)

                            if viewModel.isSearching && viewModel.results.isEmpty {
                                HStack {
                                    Spacer()
                                    ProgressView()
                                        .tint(Color.kcFeather)
                                    Spacer()
                                }
                                .padding(.vertical, 20)
                            } else if viewModel.results.isEmpty && customFoods.isEmpty {
                                VStack(spacing: 12) {
                                    HStack(spacing: 10) {
                                        Image(systemName: "fork.knife")
                                            .font(.kcIcon)
                                            .foregroundStyle(Color.kcHare)
                                        Text("Aucun résultat")
                                            .font(.kcEmptyText)
                                            .foregroundStyle(Color.kcHare)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .kcCard()

                                    Button { onCreateFood(viewModel.query) } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: "plus.circle.fill")
                                                .font(.kcIconMedium)
                                            Text("Créer « \(viewModel.query) »")
                                                .font(.kcBody)
                                        }
                                        .foregroundStyle(Color.kcFeather)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 14)
                                        .kcCard()
                                    }
                                }
                            } else {
                                LazyVStack(spacing: 0) {
                                    ForEach(Array(viewModel.results.enumerated()), id: \.element.id) { i, product in
                                        if i > 0 {
                                            Rectangle()
                                                .fill(Color.kcPolar)
                                                .frame(height: 2)
                                                .padding(.leading, Theme.cardInnerPadding)
                                        }
                                        Button { onSelect(product) } label: {
                                            FoodRow(name: product.name, brands: product.brands, detail: product.kcal.map { "\(Int($0))" } ?? "—", detailSuffix: "kcal / 100g")
                                                .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .kcCard()
                            }
                        }
                    }
                }
                .padding(.horizontal, Theme.horizontalPadding)
                .padding(.bottom, 32)
            }
        }
        .background(Color.kcPolar)
        .navigationTitle("Ajouter un aliment")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            isSearchFocused = true
            recentFoods = (try? userStore.recentFoods()) ?? []
            frequentFoods = (try? userStore.frequentFoods()) ?? []
        }
        .alert(
            "Impossible de coller ces aliments",
            isPresented: Binding(get: { pasteError != nil }, set: { if !$0 { pasteError = nil } }),
            presenting: pasteError
        ) { _ in
        } message: { error in
            Text(error.localizedDescription)
        }
    }

    /// Text field with its clear button.
    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.kcIconMedium)
                .foregroundStyle(Color.kcHare)

            TextField("Rechercher un aliment…", text: $viewModel.query)
                .font(.kcBody)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .focused($isSearchFocused)
                .onChange(of: viewModel.query) {
                    viewModel.onQueryChanged()
                    customFoods = userStore.searchCustomFoods(query: viewModel.query)
                    searchedHistory = (try? userStore.searchHistory(query: viewModel.query)) ?? []
                }

            if !viewModel.query.isEmpty {
                Button {
                    viewModel.clearSearch()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.kcIconMedium)
                        .foregroundStyle(Color.kcHare)
                }
            }
        }
        .padding(.horizontal, Theme.horizontalPadding)
        .padding(.vertical, 12)
        .background(Color.kcSnow)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusL, style: .continuous))
        .shadow(color: Color.kcSwan, radius: 0, x: 0, y: 4)
    }

    /// Ways to add foods without searching: barcode, free entry, or a list copied from Claude.
    private var shortcuts: some View {
        HStack(spacing: 8) {
            shortcut("Scanner", icon: "barcode.viewfinder", action: onScan)
            shortcut("Saisir", icon: "square.and.pencil", action: onFreeEntry)
            // Not a `PasteButton`: its font and color cannot match the other shortcuts. The cost is
            // iOS asking for permission, until "Coller depuis d'autres apps" is allowed in Settings.
            shortcut("Coller", icon: "clipboard", action: pasteFoods)
        }
    }

    private func shortcut(_ label: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(label, systemImage: icon)
                .font(.kcSubheadline)
                .foregroundStyle(Color.kcSnow)
                .frame(maxWidth: .infinity)
                .frame(height: Self.shortcutHeight)
                .background(Color.kcFeather)
                .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusS, style: .continuous))
                // Keeps the tap area at the minimum target size.
                .contentShape(Rectangle().inset(by: (Self.shortcutHeight - Theme.buttonSize) / 2))
        }
        .buttonStyle(Kc3DButton(shadow: .kcWing, depth: 3))
    }

    /// Opens the review screen for the copied text, or explains why it is not a food list.
    private func pasteFoods() {
        let text = UIPasteboard.general.string
        // Text is there but unreadable: the user just refused the paste, so there is nothing to explain.
        if text == nil, UIPasteboard.general.hasStrings { return }
        do { onPasteFoods(try PastedFoods.parse(text ?? "")) }
        catch { pasteError = error }
    }
}

// MARK: - Rows

/// A single row displaying a food item with name, brand, and calorie summary.
private struct FoodRow: View {
    let name: String
    let brands: String?
    let detail: String
    let detailSuffix: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name)
                .font(.kcBody)
                .foregroundStyle(Color.kcEel)
                .lineLimit(1)

            HStack(spacing: 8) {
                if let brands, !brands.isEmpty {
                    Text(brands)
                        .font(.kcCaption)
                        .foregroundStyle(Color.kcWolf)
                        .lineLimit(1)
                }

                Spacer()

                HStack(spacing: 3) {
                    Text(detail)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.kcFeather)
                    Text(detailSuffix)
                        .font(.kcCaption)
                        .foregroundStyle(Color.kcWolf)
                }
            }
        }
        .padding(.horizontal, Theme.cardInnerPadding)
        .padding(.vertical, 10)
    }
}
