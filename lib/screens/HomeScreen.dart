import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'scan_screen.dart';
import 'ocr_screen.dart';
import 'search_screen.dart';
import 'saved_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Variable pour suivre l'index de l'écran actuellement sélectionné dans la barre de navigation
  int _selectedIndex = 0;
  Map<String, Map<String, String>> productInfo = {
    '5900717314634': {
      'name': 'Écran solaire SPF 50',
      'brand': 'Lirene',
      'category': 'Cosmétique',
      'country': 'France',
    },
    '6194001800500': {
      'name': 'Eau minérale naturelle',
      'brand': 'Safia',
      'category': 'Boisson',
      'country': 'Tunisie',
    },
    '6194007891793': {
      'name': 'Cocktail de Fruits',
      'brand': 'Tropico',
      'category': 'Boisson',
      'country': 'Tunisie',
    },
  };
// Méthode pour déconnecter l'utilisateur
  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('isLoggedIn');
    Navigator.pushReplacementNamed(context, '/login');
  }
// Méthode pour mettre à jour les informations d'un produit
  void updateProductInfo(String barcode, Map<String, String> info) {
    setState(() {
      productInfo[barcode] = info;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = MediaQuery.of(context).platformBrightness == Brightness.dark;
    final List<Widget> screens = [
      const ScanScreen(),
      OcrScreen(),
      SearchScreen(),
      SavedScreen(productInfo: productInfo),
    ];

    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.blueAccent.withOpacity(0.1),
                    isDark ? Colors.black : Colors.white,
                  ],
                ),
              ),
            ),
          ),
          // Main Content
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Container(
                    width: MediaQuery.of(context).size.width * 0.9,
                    padding: const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "SCANY",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: Colors.blue, // Title color set to white
                          ),
                          textAlign: TextAlign.center,
                        ),
                        GestureDetector(
                          onTap: _logout,
                          child: Container(
                            padding: const EdgeInsets.all(8.0),
                            decoration: BoxDecoration(
                              color: Colors.redAccent,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.redAccent.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.logout,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Screen Content , Contenu de l'écran sélectionné
                Expanded(
                  child: screens[_selectedIndex],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavButton(
              icon: Icons.qr_code_scanner,
              label: 'Scan',
              index: 0,
            ),
            _buildNavButton(
              icon: Icons.text_snippet,
              label: 'OCR',
              index: 1,
            ),
            _buildNavButton(
              icon: Icons.search,
              label: 'Search',
              index: 2,
            ),
            _buildNavButton(
              icon: Icons.bookmark,
              label: 'Saved',
              index: 3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavButton({
    required IconData icon,
    required String label,
    required int index,
  }) {
    final isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: isSelected ? Colors.blueAccent : Colors.grey[300],
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: (isSelected ? Colors.blueAccent : Colors.grey).withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: isSelected ? Colors.white : Colors.black87,
              size: 24,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.blueAccent : Colors.black87,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}