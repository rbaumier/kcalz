import SwiftUI

/// Floating action bar shown during multi-select mode with reduce, copy, delete, and cancel actions.
struct SelectionActionBar: View {
    let count: Int
    let onDelete: () -> Void
    let onReduce: () -> Void
    let onCopy: () -> Void
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Button { onCancel() } label: {
                Text("Annuler")
                    .font(.kcBody)
                    .foregroundStyle(Color.kcSnow)
            }

            Spacer()

            Text("\(count) sél.")
                .font(.kcBody)
                .foregroundStyle(Color.kcSnow.opacity(0.7))
                .lineLimit(1)

            Spacer()

            Button { onReduce() } label: {
                Image(systemName: "percent")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.kcSnow)
                    .frame(width: Theme.buttonSize, height: Theme.buttonSize)
            }
            .accessibilityLabel("Réduire en pourcentage")
            .disabled(count == 0)
            .opacity(count == 0 ? 0.4 : 1)

            Button { onCopy() } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.kcSnow)
                    .frame(width: Theme.buttonSize, height: Theme.buttonSize)
            }
            .accessibilityLabel("Copier")
            .disabled(count == 0)
            .opacity(count == 0 ? 0.4 : 1)

            Button { onDelete() } label: {
                Image(systemName: "trash")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.kcCardinal)
                    .frame(width: Theme.buttonSize, height: Theme.buttonSize)
            }
            .accessibilityLabel("Supprimer")
            .disabled(count == 0)
            .opacity(count == 0 ? 0.4 : 1)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(Color.kcEel)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusL, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
    }
}

/// Replaces the action bar while the selected entries are scaled down with a slider.
struct SelectionReductionPanel: View {
    @Binding var percent: Int
    /// Selected entries at their saved weight.
    let entries: [FoodEntry]
    let onClose: () -> Void
    let onApply: () -> Void

    private var canApply: Bool { !entries.isEmpty && (1...99).contains(percent) }

    /// Sums the values as rows display them, so the total matches the visible lines.
    private func displayedTotals(of entries: [FoodEntry]) -> (grams: Int, kcal: Int) {
        entries.reduce(into: (grams: 0, kcal: 0)) { totals, entry in
            totals.grams += Int(entry.grams)
            totals.kcal += Int(entry.kcal)
        }
    }

    var body: some View {
        let before = displayedTotals(of: entries)
        let after = displayedTotals(of: entries.map { $0.reduced(toPercent: percent) })

        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Button { onClose() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.kcSnow)
                        .frame(width: Theme.buttonSize, height: Theme.buttonSize)
                }
                .accessibilityLabel("Fermer")

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("Garder")
                        .font(.kcBody)
                        .foregroundStyle(Color.kcSnow.opacity(0.7))
                    Text("\(percent) %")
                        .font(.kcHeadline)
                        .monospacedDigit()
                        .foregroundStyle(Color.kcSnow)
                }

                Spacer(minLength: 8)

                Button { onApply() } label: {
                    Text("Appliquer")
                        .font(.kcBody)
                        .foregroundStyle(Color.kcSnow.opacity(canApply ? 1 : 0.45))
                        .padding(.horizontal, 16)
                        .frame(height: Theme.buttonSize)
                        .background(canApply ? Color.kcFeather : Color.kcSnow.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusS, style: .continuous))
                }
                .disabled(!canApply)
            }

            Slider(
                value: Binding(get: { Double(percent) }, set: { percent = Int($0.rounded()) }),
                in: 0...100,
                step: 1
            )
            .tint(Color.kcMask)
            .accessibilityLabel("Pourcentage du poids à conserver")
            .accessibilityValue("\(percent) %, \(after.grams) grammes, \(after.kcal) kilocalories")

            HStack(alignment: .firstTextBaseline) {
                Text("\(after.grams) g · \(after.kcal) kcal")
                    .font(.kcNumberSmall)
                    .foregroundStyle(Color.kcSnow)
                Spacer(minLength: 8)
                Text(footnote(before: before, after: after))
                    .font(.kcSmallLabel)
                    .foregroundStyle(Color.kcSnow.opacity(0.7))
            }
            .monospacedDigit()
            .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 14)
        .background(Color.kcEel)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusXL, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
    }

    private func footnote(before: (grams: Int, kcal: Int), after: (grams: Int, kcal: Int)) -> String {
        switch percent {
        case 0: "À 0 %, utilise la corbeille"
        case 100: "Total sélection"
        default: "−\(before.grams - after.grams) g · −\(before.kcal - after.kcal) kcal"
        }
    }
}

/// Confirms an applied reduction and offers to restore the previous weights.
struct ReductionUndoToast: View {
    let message: String
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Text(message)
                .font(.kcBody)
                .foregroundStyle(Color.kcSnow)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 8)
            Button("Annuler") { onUndo() }
                .font(.kcBody)
                .foregroundStyle(Color.kcMask)
                .frame(minHeight: Theme.buttonSize)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 6)
        .background(Color.kcEel)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusL, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
    }
}

#Preview {
    @Previewable @State var percent = 60
    VStack(spacing: 16) {
        SelectionActionBar(count: 2, onDelete: {}, onReduce: {}, onCopy: {}, onCancel: {})
        SelectionReductionPanel(
            percent: $percent,
            entries: [
                FoodEntry(name: "Filet de poulet", grams: 180, kcalPer100g: 121, proteinsPer100g: 26, carbsPer100g: 0, fatPer100g: 2),
                FoodEntry(name: "Riz basmati cuit", grams: 200, kcalPer100g: 130, proteinsPer100g: 3, carbsPer100g: 28, fatPer100g: 0),
            ],
            onClose: {},
            onApply: {}
        )
        ReductionUndoToast(message: "2 aliments réduits à 60 %", onUndo: {})
    }
    .padding()
}
