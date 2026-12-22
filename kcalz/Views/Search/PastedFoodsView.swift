import os
import SwiftUI

private let logger = Logger(subsystem: "com.kcalz", category: "PastedFoodsView")

/// Review screen for pasted foods: nothing is saved until the user confirms.
struct PastedFoodsView: View {
    /// One pasted item with its weight as typed, so the field can be empty while editing.
    private struct Draft: Identifiable {
        let entry: FoodEntry
        var gramsText: String
        var id: UUID { entry.id }

        /// Entry at the typed weight, `nil` while that weight is not usable.
        var weighedEntry: FoodEntry? {
            guard let grams = Double(gramsText), PastedFoods.gramsRange.contains(grams) else { return nil }
            var weighed = entry
            weighed.grams = grams
            return weighed
        }
    }

    let mealBaseKcal: Double
    let dayBaseKcal: Double
    let goalKcal: Double?
    let onSave: ([FoodEntry]) throws -> Void

    @State private var drafts: [Draft]
    @State private var hasSaveFailed = false

    init(entries: [FoodEntry], mealBaseKcal: Double, dayBaseKcal: Double, goalKcal: Double?, onSave: @escaping ([FoodEntry]) throws -> Void) {
        self.mealBaseKcal = mealBaseKcal
        self.dayBaseKcal = dayBaseKcal
        self.goalKcal = goalKcal
        self.onSave = onSave
        _drafts = State(initialValue: entries.map { Draft(entry: $0, gramsText: $0.grams.kcFormatted) })
    }

    private var weighedEntries: [FoodEntry] { drafts.compactMap(\.weighedEntry) }
    private var totalKcal: Double { weighedEntries.reduce(0) { $0 + $1.kcal } }
    private var isValid: Bool { !drafts.isEmpty && weighedEntries.count == drafts.count }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 0) {
                    ForEach($drafts) { $draft in
                        row($draft)
                    }
                }
                .kcCard()

                ProjectedTotalsRow(mealKcal: mealBaseKcal + totalKcal, dayKcal: dayBaseKcal + totalKcal, goalKcal: goalKcal)

                KcPrimaryButton(label: "Ajouter", icon: "plus", enabled: isValid, action: add)
            }
            .padding(Theme.horizontalPadding)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.kcPolar)
        .navigationTitle("Aliments collés")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Aliments non ajoutés", isPresented: $hasSaveFailed) {
        } message: {
            Text("L'enregistrement a échoué. Ton journal n'a pas changé, tu peux réessayer.")
        }
    }

    private func row(_ draft: Binding<Draft>) -> some View {
        let entry = draft.wrappedValue.entry
        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.name)
                    .font(.kcBody)
                    .foregroundStyle(Color.kcEel)
                if let weighed = draft.wrappedValue.weighedEntry {
                    Text("\(Int(weighed.kcal)) kcal · P \(Int(weighed.proteins)) · G \(Int(weighed.carbs)) · L \(Int(weighed.fat))")
                        .font(.kcCaption)
                        .foregroundStyle(Color.kcWolf)
                } else {
                    Text("Poids entre 1 et 5000 g")
                        .font(.kcCaption)
                        .foregroundStyle(Color.kcCardinal)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            KcNumericField(placeholder: "0", text: draft.gramsText, font: .kcNumberSmall, width: 64)
                .padding(.vertical, 10)
                .background(Color.kcPolar)
                .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusS, style: .continuous))
                .accessibilityLabel("Grammes de \(entry.name)")
            Text("g")
                .font(.kcUnit)
                .foregroundStyle(Color.kcWolf)

            Button {
                drafts.removeAll { $0.id == entry.id }
            } label: {
                Image(systemName: "xmark")
                    .font(.kcIcon)
                    .foregroundStyle(Color.kcHare)
                    .frame(width: Theme.buttonSize, height: Theme.buttonSize)
            }
            .accessibilityLabel("Retirer \(entry.name)")
        }
        .padding(.leading, Theme.horizontalPadding)
        .padding(.vertical, 8)
    }

    /// Saves the reviewed foods; the screen stays open when saving fails so nothing is lost.
    private func add() {
        do { try onSave(weighedEntries) }
        catch {
            logger.error("add pasted foods failed: \(error)")
            hasSaveFailed = true
        }
    }
}

#Preview {
    NavigationStack {
        PastedFoodsView(
            entries: [
                FoodEntry(name: "Riz blanc cuit", grams: 180, kcalPer100g: 130, proteinsPer100g: 2.7, carbsPer100g: 28, fatPer100g: 0.3),
                FoodEntry(name: "Filet de poulet grillé", grams: 150, kcalPer100g: 165, proteinsPer100g: 31, carbsPer100g: 0, fatPer100g: 3.6),
            ],
            mealBaseKcal: 500, dayBaseKcal: 1200, goalKcal: 2000
        ) { _ in }
    }
}
