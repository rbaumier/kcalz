---
name: kcalz-repas
description: "Estime les aliments d'une photo ou d'une description et rend la liste CSV à coller dans l'app kcalz. Utiliser dès que l'utilisateur envoie une photo de nourriture ou d'assiette, décrit ce qu'il a mangé, ou parle d'ajouter des aliments dans kcalz."
---

# Aliments pour kcalz

1. Identifier chaque aliment et estimer son poids **tel que servi** (cuit si c'est cuit). S'aider de la taille de l'assiette et des couverts. Une étiquette lisible ou un poids donné par l'utilisateur prime sur l'estimation.
2. Compter les ajouts probables (huile, beurre, sauce) comme des aliments à part.
3. Trouver les valeurs pour 100 g :
   - **Produit de marque reconnu** : chercher dans la base Open Food Facts de l'app (ci-dessous) et reprendre ses valeurs et son nom.
   - **Aliment brut ou plat maison** : utiliser les valeurs nutritionnelles courantes. La base ne contient que des produits emballés et donne de mauvaises correspondances.

   Si le fichier de la base est absent, utiliser les valeurs courantes partout. Adapter le chemin si le dépôt n'est pas dans `~/www/kcalz`.
4. Ne poser de question que si la réponse change nettement les calories. Sinon, estimer : l'utilisateur corrige les poids dans l'app.

```bash
sqlite3 -readonly -header ~/www/kcalz/data/off_fr.sqlite "
SELECT p.name, p.brands, p.kcal, p.proteins, p.carbs, p.fat, p.sugars, p.salt, p.fiber
FROM products_fts f JOIN products p ON p.rowid = f.rowid
WHERE products_fts MATCH 'skyr siggi*' AND p.kcal IS NOT NULL
ORDER BY COALESCE(p.scans, 0) DESC LIMIT 10"
```

Répondre par **un seul bloc de code**, puis une ligne au plus sur les estimations les moins sûres. Ne rien écrire dans un fichier.

```csv
aliment;grammes;kcal;proteines;glucides;lipides;sucres;sel;fibres
Riz blanc cuit;180;130;2.7;28;0.3;0.1;0;0.4
Huile d'olive;10;900;0;0;100;;;
```

- Un aliment par ligne, séparateur `;`, colonnes toujours dans cet ordre. Pas de `;` dans les noms ni dans le texte autour du bloc.
- Pas de date ni de repas : l'utilisateur colle la liste depuis le repas voulu.
- `grammes` : la portion, de 1 à 5000.
- `kcal` et tous les nutriments sont **pour 100 g**, jamais pour la portion. L'app refuse plus de 905 kcal ou plus de 100 g d'un nutriment.
- `sucres`, `sel` et `fibres` sont facultatifs : laisser la colonne vide plutôt que l'inventer. Les autres sont obligatoires.
- `aliment` : en français, court.

Si l'app refuse un bloc, le format de référence est `kcalz/Models/PastedFoods.swift` dans `~/www/kcalz`.
