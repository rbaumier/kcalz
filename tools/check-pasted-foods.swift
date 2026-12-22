// Checks the pasted-foods parser on the Mac, without a simulator. From the repo root:
//   swiftc -swift-version 6 -o /tmp/check-pasted-foods tools/check-pasted-foods.swift \
//     kcalz/Models/{PastedFoods,FoodEntry}.swift && /tmp/check-pasted-foods
import Foundation

@main
struct CheckPastedFoods {
    static func main() throws {
        let entries = try PastedFoods.parse("""
        Voici :
        ```csv
        aliment;grammes;kcal;proteines;glucides;lipides;sucres;sel;fibres
        Riz, blanc cuit;200;130;2,7;28;0.3;;;0.4
        Huile d'olive;10;900;0;0;100
        ```
        """)
        precondition(entries.map(\.name) == ["Riz, blanc cuit", "Huile d'olive"])
        precondition(entries[0].kcal == 260)
        precondition(entries[0].proteinsPer100g == 2.7)
        precondition(entries[0].sugarsPer100g == nil)
        precondition(entries[0].fiberPer100g == 0.4)
        precondition(entries[1].fiberPer100g == nil)

        expect(.unreadable, from: "bonjour")
        expect(.unreadable, from: "aliment;grammes;kcal;proteines;glucides;lipides;sucres;sel;fibres")
        expect(.invalidItem("Riz"), from: "Riz;200;130;2.7;28")
        expect(.invalidItem("Riz"), from: "Riz;200;;2.7;28;0.3")
        expect(.invalidItem("Riz"), from: "Riz;200;130;2.7;28;0.3;0;0;0;0")
        expect(.invalidItem("Riz"), from: "Riz;beaucoup;130;2.7;28;0.3")
        expect(.invalidItem("Riz"), from: "Riz;0;130;2.7;28;0.3")
        expect(.invalidItem("Riz"), from: "Riz;inf;130;2.7;28;0.3")
        expect(.invalidItem("Riz"), from: "Riz;200;-1;2.7;28;0.3")
        expect(.invalidItem("Riz"), from: "Riz;200;1200;2.7;28;0.3")
        expect(.invalidItem("aliment sans nom"), from: ";200;130;2.7;28;0.3")
        print("ok")
    }

    private static func expect(_ expected: PastedFoodsError, from text: String) {
        do {
            _ = try PastedFoods.parse(text)
            preconditionFailure("expected \(expected)")
        } catch {
            precondition(error == expected, "expected \(expected), got \(error)")
        }
    }
}
