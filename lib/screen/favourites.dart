import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'detail.dart';
import 'home.dart';

class FavouritesPage extends StatefulWidget {
  const FavouritesPage({super.key});
  @override
  State<FavouritesPage> createState() => _FavouritesPageState();
}

class _FavouritesPageState extends State<FavouritesPage> {
  List<Country> favouriteCountries = [];
  bool _sortAscending = true;

  @override
  void initState() {
    super.initState();
    _loadFavourites();
  }

  Future<void> _loadFavourites() async {
    final prefs = await SharedPreferences.getInstance();
    final favouritesData = prefs.getStringList('favourite_countries') ?? [];

    setState(() {
      favouriteCountries = favouritesData.map((jsonString) {
        final Map<String, dynamic> json = jsonDecode(jsonString);
        return Country.fromJson(json);
      }).toList();
      _sortFavourites();
    });
  }

  void _sortFavourites() {
    favouriteCountries.sort((a, b) {
      if (_sortAscending) {
        return a.name.compareTo(b.name);
      } else {
        return b.name.compareTo(a.name);
      }
    });
  }

  void _toggleSort() {
    setState(() {
      _sortAscending = !_sortAscending;
      _sortFavourites();
    });
  }

  Future<void> _removeFromFavourites(Country country) async {
    final prefs = await SharedPreferences.getInstance();
    final favouritesData = prefs.getStringList('favourite_countries') ?? [];

    favouritesData.removeWhere((jsonString) {
      final Map<String, dynamic> json = jsonDecode(jsonString);
      return json['name'] == country.name;
    });

    await prefs.setStringList('favourite_countries', favouritesData);
    _loadFavourites();
  }

  Future<void> _clearAllFavourites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('favourite_countries');
    _loadFavourites();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('All favourites cleared'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showConfirmationDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Clear All Favourites'),
          content: const Text(
            'Are you sure you want to remove all favourite countries?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _clearAllFavourites();
              },
              child: const Text(
                'Clear All',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Favourite Countries',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.pink[600],
        elevation: 0,
        actions: [
          if (favouriteCountries.isNotEmpty) ...[
            IconButton(
              icon: Icon(
                _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                color: Colors.white,
              ),
              onPressed: _toggleSort,
              tooltip: _sortAscending ? 'Sort Z-A' : 'Sort A-Z',
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.white),
              onPressed: _showConfirmationDialog,
              tooltip: 'Clear all favourites',
            ),
          ],
        ],
      ),
      body: favouriteCountries.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No favourite countries yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 32.0),
                    child: Text(
                      'Tap the heart icon on country details to add favourites',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Sort Indicator
                if (favouriteCountries.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Sorted: ${_sortAscending ? 'A-Z' : 'Z-A'}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                // Count
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    '${favouriteCountries.length} favourite countr${favouriteCountries.length == 1 ? 'y' : 'ies'}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: favouriteCountries.length,
                    itemBuilder: (context, index) {
                      final country = favouriteCountries[index];
                      return Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: Container(
                              width: 60,
                              height: 40,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: country.hasValidFlag
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: Image.network(
                                        country.effectiveFlagUrl,
                                        width: 50,
                                        height: 30,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                              return const Center(
                                                child: Icon(
                                                  Icons.flag,
                                                  color: Colors.grey,
                                                  size: 20,
                                                ),
                                              );
                                            },
                                        loadingBuilder:
                                            (context, child, loadingProgress) {
                                              if (loadingProgress == null)
                                                return child;
                                              return const Center(
                                                child: SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                      ),
                                                ),
                                              );
                                            },
                                      ),
                                    )
                                  : const Center(
                                      child: Icon(
                                        Icons.flag,
                                        color: Colors.grey,
                                        size: 20,
                                      ),
                                    ),
                            ),
                            title: Text(
                              country.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  country.region,
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                                Text(
                                  'Population: ${_formatPopulation(country.population)}',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.favorite,
                                    color: Colors.pink,
                                    size: 24,
                                  ),
                                  onPressed: () =>
                                      _removeFromFavourites(country),
                                  tooltip: 'Remove from favourites',
                                ),
                                const Icon(
                                  Icons.arrow_forward_ios,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                              ],
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      DetailPage(country: country),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  String _formatPopulation(int population) {
    if (population >= 1000000) {
      return '${(population / 1000000).toStringAsFixed(1)}M';
    } else if (population >= 1000) {
      return '${(population / 1000).toStringAsFixed(1)}K';
    }
    return population.toString();
  }
}
