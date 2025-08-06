import 'package:flutter/material.dart';

class ProductInfoScreen extends StatelessWidget {
  final String barcode;
  final Map<String, Map<String, String>> productInfo;

  const ProductInfoScreen({
    Key? key,
    required this.barcode,
    required this.productInfo,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final product = productInfo[barcode];

    if (product != null) {
      // Debug (optionnel) : afficher le code-barres dans la console
      debugPrint("Produit trouvé : $barcode");
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Détails du produit"),
      ),
      body: product != null
          ? Padding(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Code-barres : $barcode", style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 10),
                Text("Nom : ${product['name']}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text("Marque : ${product['brand']}"),
                Text("Catégorie : ${product['category']}"),
                Text("Pays : ${product['country']}"),
              ],
            ),
          ),
        ),
      )
          : const Center(
        child: Text(
          "Produit non trouvé.",
          style: TextStyle(fontSize: 16),
        ),
      ),
    );
  }
}
