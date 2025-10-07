import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'home.dart';

class DetailPage extends StatefulWidget {
  final Country country;
  const DetailPage({super.key, required this.country});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  bool isFavourite = false;

  @override
  void initState() {
    super.initState();
    _checkIfFavourite();
  }

  Future<void> _checkIfFavourite() async {
    final prefs = await SharedPreferences.getInstance();
    final favouritesData = prefs.getStringList('favourite_countries') ?? [];

    setState(() {
      isFavourite = favouritesData.any((jsonString) {
        final Map<String, dynamic> json = jsonDecode(jsonString);
        return json['name'] == widget.country.name;
      });
    });
  }

  Future<void> _toggleFavourite() async {
    final prefs = await SharedPreferences.getInstance();
    final favouritesData = prefs.getStringList('favourite_countries') ?? [];

    // Debug: Print data sebelum disimpan
    print('=== SAVING TO FAVOURITES ===');
    print('Name: ${widget.country.name}');
    print('Original Flag: ${widget.country.flagsPng}');
    print('Effective Flag: ${widget.country.effectiveFlagUrl}');

    if (isFavourite) {
      // Remove from favourites
      favouritesData.removeWhere((jsonString) {
        final Map<String, dynamic> json = jsonDecode(jsonString);
        return json['name'] == widget.country.name;
      });
    } else {
      // Add to favourites - gunakan effectiveFlagUrl untuk memastikan ada flag
      final countryToSave = Country(
        name: widget.country.name,
        region: widget.country.region,
        population: widget.country.population,
        capital: widget.country.capital,
        flagsPng: widget.country.flagsPng ?? widget.country.effectiveFlagUrl,
        languages: widget.country.languages,
        currencies: widget.country.currencies,
      );

      final countryJson = countryToSave.toJson();
      print('Saving country: $countryJson');
      favouritesData.add(jsonEncode(countryJson));
    }

    await prefs.setStringList('favourite_countries', favouritesData);
    setState(() {
      isFavourite = !isFavourite;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFavourite ? 'Added to favourites!' : 'Removed from favourites!',
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final flagUrl = widget.country.effectiveFlagUrl;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.country.name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.blue[800],
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              isFavourite ? Icons.favorite : Icons.favorite_border,
              color: isFavourite ? Colors.pink : Colors.white,
            ),
            onPressed: _toggleFavourite,
            tooltip: isFavourite
                ? 'Remove from favourites'
                : 'Add to favourites',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Flag Section - selalu gunakan effectiveFlagUrl
            Container(
              width: double.infinity,
              height: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: flagUrl.isNotEmpty
                    ? Image.network(
                        flagUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          print('Error loading flag: $error');
                          return _buildFlagPlaceholder();
                        },
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        },
                      )
                    : _buildFlagPlaceholder(),
              ),
            ),

            const SizedBox(height: 24),

            // Country Information Section
            const Text(
              'Country Information',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),

            const SizedBox(height: 16),

            _buildInfoItem(
              icon: Icons.public,
              label: 'Region',
              value: widget.country.region,
            ),

            _buildInfoItem(
              icon: Icons.location_city,
              label: 'Capital',
              value: widget.country.capital ?? 'Not specified',
            ),

            _buildInfoItem(
              icon: Icons.people,
              label: 'Population',
              value: _formatPopulation(widget.country.population),
            ),

            // Languages Section
            if (widget.country.languages != null &&
                widget.country.languages!.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  const Text(
                    'Languages',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.country.languages!
                        .map(
                          (language) => Chip(
                            label: Text(
                              language,
                              style: const TextStyle(fontSize: 14),
                            ),
                            backgroundColor: Colors.blue[50],
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),

            // Currencies Section
            if (widget.country.currencies != null &&
                widget.country.currencies!.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  const Text(
                    'Currencies',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.country.currencies!
                        .map(
                          (currency) => Chip(
                            label: Text(
                              currency,
                              style: const TextStyle(fontSize: 14),
                            ),
                            backgroundColor: Colors.green[50],
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFlagPlaceholder() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.flag, size: 64, color: Colors.grey),
          SizedBox(height: 8),
          Text('Flag not available', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.blue[700], size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatPopulation(int population) {
    if (population >= 1000000) {
      return '${(population / 1000000).toStringAsFixed(1)} Million';
    } else if (population >= 1000) {
      return '${(population / 1000).toStringAsFixed(1)} Thousand';
    }
    return population.toString();
  }
}
