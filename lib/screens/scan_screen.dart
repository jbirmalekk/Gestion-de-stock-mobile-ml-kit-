import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'product_info_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen();

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with SingleTickerProviderStateMixin {
  CameraController? _cameraController;
  late BarcodeScanner _barcodeScanner;
  String scannedText = "Scan a barcode or QR code";
  XFile? _selectedImage;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final Map<String, Map<String, String>> productInfo = {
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

  @override
  void initState() {
    super.initState();
    _barcodeScanner = BarcodeScanner();
    _initializeCamera();
    _mockSavedData(); // Simule des données sauvegardées
    _loadSavedBarcodes(); // Charge les codes-barres sauvegardés
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  void _shareScan(String result) {
    Share.share('Scan result : $result');
  }

  void _copyToClipboard(String result) {
    Clipboard.setData(ClipboardData(text: result));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Copied to clipboard")),
    );
  }

  void _shareViaSMS(String message) async {
    final Uri smsUri = Uri(scheme: 'sms', queryParameters: {'body': message});
    if (await canLaunchUrl(smsUri)) {
      await launchUrl(smsUri);
    }
  }

  void _shareViaEmail(String subject, String body) async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      queryParameters: {
        'subject': subject,
        'body': body,
      },
    );
    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    }
  }

  void _shareViaWhatsApp(String message) async {
    final Uri whatsappUri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(whatsappUri)) {
      await launchUrl(whatsappUri);
    }
  }
  // Méthode pour initialiser la caméra
  Future<void> _initializeCamera() async {
    await _requestCameraPermission();
    final cameras = await availableCameras();
    final camera = cameras.firstWhere((cam) => cam.lensDirection == CameraLensDirection.back);
    _cameraController = CameraController(camera, ResolutionPreset.high);
    await _cameraController!.initialize();
    if (!mounted) return;
    setState(() {});
  }
  // Méthode pour simuler des données sauvegardées
  Future<void> _mockSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('history', ['6194001800500', '5900717314634']);
  }
  // Méthode pour charger les codes-barres sauvegardés
  Future<void> _loadSavedBarcodes() async {
    final prefs = await SharedPreferences.getInstance();
    final savedBarcodes = prefs.getStringList('history') ?? [];
    debugPrint("Codes sauvegardés : $savedBarcodes");
  }

  Future<void> _requestCameraPermission() async {
    var status = await Permission.camera.request();
    if (status.isDenied || status.isPermanentlyDenied) {
      await openAppSettings();
    }
  }

  Future<void> _pickImageAndScan() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = pickedFile;
        scannedText = "Analysis in progress...";
      });

      final inputImage = InputImage.fromFilePath(pickedFile.path);
      final barcodes = await _barcodeScanner.processImage(inputImage);

      if (barcodes.isNotEmpty) {
        final barcode = barcodes.first.displayValue ?? "";
        await _saveToHistory(barcode);
        setState(() {
          scannedText = "Code detected : $barcode\nSearch for information...";
        });
        _displayProductInfo(barcode);
      } else {
        setState(() {
          scannedText = "No code detected on the image.";
        });
      }
    } else {
      setState(() {
        scannedText = "No images selected.";
      });
    }
  }

  Future<void> _pickImageAndScanText() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      final inputImage = InputImage.fromFilePath(pickedFile.path);

      // Analyse du texte (OCR)
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
      String fullText = recognizedText.text;
      await textRecognizer.close();

      // Analyse des codes-barres
      final barcodeScanner = BarcodeScanner();
      final List<Barcode> barcodes = await barcodeScanner.processImage(inputImage);
      await barcodeScanner.close();

      // Traitement des résultats
      if (barcodes.isNotEmpty) {
        final barcode = barcodes.first.displayValue ?? "";
        await _saveToHistory(barcode);

        if (productInfo.containsKey(barcode)) {
          _displayProductInfo(barcode);
        } else {
          setState(() {
            scannedText = "Text detected :\n$fullText\n\nCode detected : $barcode\nProduit non enregistré.";
          });
        }
      } else {
        setState(() {
          scannedText = "Text detected :\n$fullText\n\nNo code detected.";
        });
      }
    }
  }
// Méthode pour afficher les informations d'un produit
  void _displayProductInfo(String barcode) {
    if (productInfo.containsKey(barcode)) {
      final product = productInfo[barcode]!;
      setState(() {
        scannedText = ''' 
Barcode : $barcode
Name : ${product['name']}
Brand : ${product['brand']}
Category : ${product['category']}
Country : ${product['country']}
''';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Product found : ${product['name']}"),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      setState(() {
        scannedText = "Product not found for code : $barcode";
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Product not found"),
          backgroundColor: Colors.red,
        ),
      );
    }
    _animationController.forward(from: 0);
  }


// Méthode pour sauvegarder un produit dans l'historique
  Future<void> _saveToHistory(String barcode) async {
    final prefs = await SharedPreferences.getInstance();
    final savedProducts = prefs.getStringList('saved_products') ?? [];

    if (!productInfo.containsKey(barcode)) return;

    final product = productInfo[barcode]!;

    final productJson = {
      'barcode': barcode,
      'name': product['name'],
      'brand': product['brand'],
      'category': product['category'],
      'country': product['country'],
    };

    final alreadyExists = savedProducts.any((item) => item.contains(barcode));

    if (!alreadyExists) {
      savedProducts.add(productJson.toString());
      await prefs.setStringList('saved_products', savedProducts);
    }
  }
  // Méthode pour scanner un code-barres via la caméra
  void _scanBarcode() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;

    try {
      final image = await _cameraController!.takePicture();
      final inputImage = InputImage.fromFilePath(image.path);
      final barcodes = await _barcodeScanner.processImage(inputImage);

      if (barcodes.isNotEmpty) {
        final code = barcodes.first.displayValue ?? "";

        await _saveToHistory(code);

        if (productInfo.containsKey(code)) { // Vérifie si le produit est connu
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ProductInfoScreen(
                barcode: code,
                productInfo: productInfo,
              ),
            ),
          );
        } else {
          setState(() {
            scannedText = "Code detected : $code\nUnregistered product.";
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Product not found"),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } else {
        setState(() {
          scannedText = "No codes detected.";
        });
      }
    } catch (e) {
      setState(() {
        scannedText = "Scan error: $e";
      });
    }
    _animationController.forward(from: 0);
  }
// Méthode pour scanner un QR code via la caméra
  void _scanQRCode() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;

    try {
      final image = await _cameraController!.takePicture();
      final inputImage = InputImage.fromFilePath(image.path);
      final barcodes = await _barcodeScanner.processImage(inputImage);

      final qrCodes = barcodes.where((b) => b.format == BarcodeFormat.qrCode).toList();

      if (qrCodes.isNotEmpty) {
        final qrData = qrCodes.first.displayValue ?? "";
        setState(() {
          scannedText = "QR Code detected : $qrData";
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("QR Code : $qrData"), backgroundColor: Colors.blueAccent),
        );
      } else {
        setState(() {
          scannedText = "No QR Code detected.";
        });
      }
    } catch (e) {
      setState(() {
        scannedText = "Error QR : $e";
      });
    }
    _animationController.forward(from: 0);
  }

  void _resetScan() {
    setState(() {
      scannedText = "Scan a barcode or QR code";
      _selectedImage = null;
    });
    _animationController.forward(from: 0);
  }

  Future<void> addToFavorites(String scan) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> favorites = prefs.getStringList('favorites') ?? [];
    if (!favorites.contains(scan)) {
      favorites.add(scan);
      await prefs.setStringList('favorites', favorites);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Added to favorites")),
      );
    }
  }

  Future<List<String>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('favorites') ?? [];
  }

  void _showShareOptions(String result) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white.withOpacity(0.95),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy, color: Colors.blue),
              title: const Text('Copy to clipboard'),
              onTap: () {
                _copyToClipboard(result);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.share, color: Colors.green),
              title: const Text('Share'),
              onTap: () {
                _shareScan(result);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.sms, color: Colors.orange),
              title: const Text('Share via SMS'),
              onTap: () {
                _shareViaSMS(result);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.email, color: Colors.red),
              title: const Text('Share via Email'),
              onTap: () {
                _shareViaEmail('Scan Result', result);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.phone_android_rounded, color: Colors.green),
              title: const Text('Share via WhatsApp'),
              onTap: () {
                _shareViaWhatsApp(result);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _barcodeScanner.close();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      body: Stack(
        children: [
          // Full-screen Camera Preview
          Positioned.fill(
            child: _selectedImage != null
                ? Container(
              height: MediaQuery.of(context).size.height * 0.6, // Réduit la hauteur à 60% de l'écran
              child: Image.file(
                File(_selectedImage!.path),
                fit: BoxFit.contain, // Ajuste l'image sans déformation
              ),
            )
                : CameraPreview(_cameraController!),
          ),
          // Overlay for Scanning Focus
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.3),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withOpacity(0.3),
                  ],
                ),
              ),
              child: Center(
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.7,
                  height: MediaQuery.of(context).size.width * 0.7,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 2),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Scan Result Card
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 50.0),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.9,
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Text(
                    scannedText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Bottom Navigation Bar
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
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
                  _buildActionButton(
                    icon: Icons.camera_alt,
                    label: "Barcode",
                    onPressed: _scanBarcode,
                  ),
                  _buildActionButton(
                    icon: Icons.qr_code,
                    label: "QR Code",
                    onPressed: _scanQRCode,
                  ),
                  _buildActionButton(
                    icon: Icons.photo,
                    label: "Gallery",
                    onPressed: _pickImageAndScan,
                  ),
                  _buildActionButton(
                    icon: Icons.refresh,
                    label: "Reset",
                    onPressed: _resetScan,
                    color: Colors.redAccent,
                  ),
                ],
              ),
            ),
          ),
          // Side Action Buttons
          Positioned(
            right: 16,
            top: MediaQuery.of(context).size.height * 0.15,
            child: Column(
              children: [
                _buildSideButton(
                  icon: _cameraController?.value.flashMode == FlashMode.torch
                      ? Icons.flash_off
                      : Icons.flash_on,
                  onPressed: () async {
                    if (_cameraController?.value.flashMode == FlashMode.torch) {
                      await _cameraController?.setFlashMode(FlashMode.off);
                    } else {
                      await _cameraController?.setFlashMode(FlashMode.torch);
                    }
                    setState(() {});
                  },
                ),
                const SizedBox(height: 16),
                _buildSideButton(
                  icon: Icons.favorite_border,
                  onPressed: () async {
                    await addToFavorites(scannedText);
                  },
                ),
                const SizedBox(height: 16),
                _buildSideButton(
                  icon: Icons.share,
                  onPressed: () => _showShareOptions(scannedText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color color = Colors.blueAccent,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.black87,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSideButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.black87, size: 24),
      ),
    );
  }
}