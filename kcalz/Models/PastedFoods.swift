import Foundation

/// Why a pasted text cannot become foods.
enum PastedFoodsError: LocalizedError, Equatable {
    case unreadable
    case invalidItem(String)

    var errorDescription: String? {
        switch self {
        case .unreadable:
            "Le texte copié n'est pas une liste d'aliments. Copie le bloc entier donné par Claude, puis réessaie."
        case .invalidItem(let name):
            "Les valeurs de « \(name) » sont incomplètes ou pas plausibles. Demande à Claude de les vérifier."
        }
    }
}

/// Reads the food list Claude estimates from a photo, pasted as CSV with one food per line:
/// `aliment;grammes;kcal;proteines;glucides;lipides;sucres;sel;fibres`, nutrients per 100 g.
/// The last three may be empty or missing. The `kcalz-repas` Claude skill writes this format.
enum PastedFoods {
    /// Portion weights accepted for one item.
    static let gramsRange: ClosedRange<Double> = 1...5000
    /// Pure fat is about 900 kcal per 100 g: anything above is a value for the whole portion.
    private static let kcalPer100gRange: ClosedRange<Double> = 0...905
    private static let nutrientPer100gRange: ClosedRange<Double> = 0...100

    // A semicolon leaves commas free for food names and French decimals.
    private static let separator: Character = ";"
    private static let headerName = "aliment"
    private static let requiredColumnCount = 6
    private static let columnCount = 9

    /// Reads every CSV line of `text`, ignoring the header and any prose or code fence around it.
    static func parse(_ text: String) throws(PastedFoodsError) -> [FoodEntry] {
        var entries: [FoodEntry] = []
        for line in text.split(whereSeparator: \.isNewline) where line.contains(separator) {
            let fields = line.split(separator: separator, omittingEmptySubsequences: false)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            if fields[0].lowercased() == headerName { continue }
            entries.append(try foodEntry(from: fields))
        }
        guard !entries.isEmpty else { throw .unreadable }
        return entries
    }

    private static func foodEntry(from fields: [String]) throws(PastedFoodsError) -> FoodEntry {
        let name = fields[0]
        let invalid = PastedFoodsError.invalidItem(name.isEmpty ? "aliment sans nom" : name)
        guard !name.isEmpty, (requiredColumnCount...columnCount).contains(fields.count) else { throw invalid }

        /// Value of a column, `nil` when it is empty or missing.
        func number(_ column: Int, in range: ClosedRange<Double>) throws(PastedFoodsError) -> Double? {
            guard column < fields.count, !fields[column].isEmpty else { return nil }
            guard let value = Double(fields[column].replacingOccurrences(of: ",", with: ".")),
                  range.contains(value) else { throw invalid }
            return value
        }

        guard let grams = try number(1, in: gramsRange),
              let kcal = try number(2, in: kcalPer100gRange),
              let proteins = try number(3, in: nutrientPer100gRange),
              let carbs = try number(4, in: nutrientPer100gRange),
              let fat = try number(5, in: nutrientPer100gRange)
        else { throw invalid }

        return FoodEntry(
            name: name,
            grams: grams,
            kcalPer100g: kcal,
            proteinsPer100g: proteins,
            carbsPer100g: carbs,
            fatPer100g: fat,
            sugarsPer100g: try number(6, in: nutrientPer100gRange),
            saltPer100g: try number(7, in: nutrientPer100gRange),
            fiberPer100g: try number(8, in: nutrientPer100gRange)
        )
    }
}
