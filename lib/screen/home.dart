import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'detail.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<Country>> _countriesFuture;
  List<Country> _filteredCountries = [];
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  bool _sortAscending = true;

  @override
  void initState() {
    super.initState();
    _countriesFuture = _fetchCountries();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Country>> _fetchCountries() async {
    try {
      final uri = Uri.parse(
        'https://restcountries.com/v3.1/all?fields=name,capital,region,population,flags,cca2,cca3,languages,currencies',
      );

      final client = HttpClient();
      final request = await client.getUrl(uri);
      final response = await request.close();

      if (response.statusCode == 200) {
        final respBody = await response.transform(utf8.decoder).join();
        final List<dynamic> jsonData = jsonDecode(respBody);

        final List<Country> countries = [];
        for (final item in jsonData) {
          try {
            final country = Country.fromJson(item);
            countries.add(country);
          } catch (e) {
            print('Error parsing country: $e');
          }
        }

        // Sort countries A-Z by default
        countries.sort((a, b) => a.name.compareTo(b.name));

        client.close();
        return countries;
      } else {
        client.close();
        throw Exception('HTTP ${response.statusCode}');
      }
    } catch (e) {
      print('Fetch error: $e');
      throw Exception('Failed to load countries: $e');
    }
  }

  void _filterCountries(String query) {
    if (query.isEmpty) {
      setState(() {
        _isSearching = false;
      });
      return;
    }

    _countriesFuture.then((allCountries) {
      setState(() {
        _isSearching = true;
        _filteredCountries = allCountries.where((country) {
          final name = country.name.toLowerCase();
          final region = country.region.toLowerCase();
          final searchLower = query.toLowerCase();
          return name.contains(searchLower) || region.contains(searchLower);
        }).toList();

        _sortCountries(_filteredCountries);
      });
    });
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _isSearching = false;
    });
  }

  void _refreshData() {
    setState(() {
      _countriesFuture = _fetchCountries();
    });
  }

  void _toggleSort() {
    setState(() {
      _sortAscending = !_sortAscending;
    });

    _countriesFuture.then((allCountries) {
      setState(() {
        if (_isSearching) {
          _sortCountries(_filteredCountries);
        }
      });
    });
  }

  void _sortCountries(List<Country> countries) {
    countries.sort((a, b) {
      if (_sortAscending) {
        return a.name.compareTo(b.name);
      } else {
        return b.name.compareTo(a.name);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'World Countries',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.blue[800],
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
              color: Colors.white,
            ),
            onPressed: _toggleSort,
            tooltip: _sortAscending ? 'Sort Z-A' : 'Sort A-Z',
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _refreshData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search countries...',
                hintStyle: TextStyle(color: Colors.grey[600], fontSize: 16),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.grey),
                        onPressed: _clearSearch,
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.blue[500]!, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              style: const TextStyle(fontSize: 16, color: Colors.black87),
              onChanged: _filterCountries,
            ),
          ),
          // Sort Indicator
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Sorted: ${_sortAscending ? 'A-Z' : 'Z-A'}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Countries List
          Expanded(
            child: FutureBuilder<List<Country>>(
              future: _countriesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Loading countries...'),
                      ],
                    ),
                  );
                } else if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Colors.red,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Error: ${snapshot.error}',
                            style: const TextStyle(color: Colors.red),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _refreshData,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.public, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No countries found'),
                      ],
                    ),
                  );
                }

                List<Country> displayList = _isSearching
                    ? _filteredCountries
                    : snapshot.data!;

                if (_isSearching) {
                  _sortCountries(displayList);
                }

                if (_isSearching && displayList.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No countries found for your search'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: displayList.length,
                  itemBuilder: (context, index) {
                    final country = displayList[index];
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
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                            color: Colors.grey,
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

class Country {
  final String name;
  final String region;
  final String? capital;
  final int population;
  final String? flagsPng;
  final List<String>? languages;
  final List<String>? currencies;

  Country({
    required this.name,
    required this.region,
    required this.population,
    this.capital,
    this.flagsPng,
    this.languages,
    this.currencies,
  });

  factory Country.fromJson(Map<String, dynamic> json) {
    // Handle name field - restcountries v3 structure
    String name = 'Unknown';
    if (json['name'] is Map) {
      name =
          json['name']['common']?.toString() ??
          json['name']['official']?.toString() ??
          'Unknown';
    } else {
      name = json['name']?.toString() ?? 'Unknown';
    }

    // Handle region
    String region = json['region']?.toString() ?? 'Unknown';

    // Handle capital - it's an array in v3
    String? capital;
    if (json['capital'] is List && (json['capital'] as List).isNotEmpty) {
      capital = (json['capital'] as List).first?.toString();
    } else {
      capital = json['capital']?.toString();
    }

    // Handle population
    int population = 0;
    if (json['population'] != null) {
      population = (json['population'] is int)
          ? json['population']
          : int.tryParse(json['population'].toString()) ?? 0;
    }

    // Handle flags - Pastikan selalu dapat flag URL
    String? flagsPng;
    if (json['flags'] is Map) {
      flagsPng =
          json['flags']['png']?.toString() ?? json['flags']['svg']?.toString();
    }

    // Jika flags masih null, generate dari country code
    if (flagsPng == null && json['cca2'] != null) {
      final countryCode = json['cca2'].toString().toLowerCase();
      flagsPng = 'https://flagcdn.com/w320/$countryCode.png';
    }

    // Jika masih null, coba dari cca3
    if (flagsPng == null && json['cca3'] != null) {
      final countryCode = json['cca3'].toString().toLowerCase();
      flagsPng = 'https://flagcdn.com/w320/$countryCode.png';
    }

    // Handle languages - v3 structure (Map instead of List)
    List<String>? languages;
    if (json['languages'] is Map) {
      languages = (json['languages'] as Map).values
          .map((e) => e.toString())
          .toList();
    }

    // Handle currencies - v3 structure (Map instead of List)
    List<String>? currencies;
    if (json['currencies'] is Map) {
      currencies = (json['currencies'] as Map).values
          .where((c) => c is Map)
          .map(
            (c) =>
                c['name']?.toString() ?? c['symbol']?.toString() ?? 'Unknown',
          )
          .toList();
    }

    return Country(
      name: name,
      region: region,
      population: population,
      capital: capital,
      flagsPng: flagsPng,
      languages: languages,
      currencies: currencies,
    );
  }

  // Untuk penyimpanan di SharedPreferences
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'region': region,
      'population': population,
      'capital': capital,
      'flagsPng': flagsPng ?? effectiveFlagUrl,
      'languages': languages,
      'currencies': currencies,
    };
  }

  // Method untuk mendapatkan flag URL dengan fallback
  String get effectiveFlagUrl {
    if (flagsPng != null && flagsPng!.isNotEmpty) {
      return flagsPng!;
    }

    // Fallback berdasarkan nama negara - hanya untuk negara yang umum
    final countryCodeMap = {
      'afghanistan': 'af',
      'albania': 'al',
      'american samoa': 'as',
      'belgium': 'be',
      'indonesia': 'id',
      'lithuania': 'lt',
      'united states': 'us',
      'japan': 'jp',
      'germany': 'de',
      'france': 'fr',
      'united kingdom': 'gb',
      'china': 'cn',
      'india': 'in',
      'brazil': 'br',
      'australia': 'au',
      'canada': 'ca',
      'russia': 'ru',
      'south korea': 'kr',
      'italy': 'it',
      'spain': 'es',
      'mexico': 'mx',
      'south africa': 'za',
      'egypt': 'eg',
      'nigeria': 'ng',
      'kenya': 'ke',
      'turkey': 'tr',
      'saudi arabia': 'sa',
      'pakistan': 'pk',
      'bangladesh': 'bd',
      'vietnam': 'vn',
      'thailand': 'th',
      'malaysia': 'my',
      'singapore': 'sg',
      'philippines': 'ph',
    };

    final code = countryCodeMap[name.toLowerCase()];
    return code != null
        ? 'https://flagcdn.com/w320/$code.png'
        : ''; // Return empty string jika tidak ada fallback
  }

  // Check if country has a valid flag URL
  bool get hasValidFlag {
    return effectiveFlagUrl.isNotEmpty;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Country && other.name == name;
  }

  @override
  int get hashCode => name.hashCode;
}
