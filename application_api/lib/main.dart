import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Race de Chiens',
    theme: ThemeData(primarySwatch: Colors.blue),
    home: const DogBreedSlideshow(),
  );
}

class DogBreed {
  final String name;
  final String lifeSpan;
  final String temperament;
  final String imageUrl;
  final String breedGroup;

  DogBreed({
    required this.name,
    required this.lifeSpan,
    required this.temperament,
    required this.imageUrl,
    required this.breedGroup,
  });

  factory DogBreed.fromJson(Map<String, dynamic> json) => DogBreed(
    name: json['name'] ?? '',
    breedGroup: json['breed_group'] ?? '',
    lifeSpan: json['life_span'] ?? '',
    temperament: json['temperament'] ?? '',
    imageUrl: json['reference_image_id'] != null
        ? 'https://cdn2.thedogapi.com/images/${json['reference_image_id']}.jpg'
        : '',
  );
}

class DogBreedSlideshow extends StatefulWidget {
  const DogBreedSlideshow({super.key});
  @override
  State<DogBreedSlideshow> createState() => _DogBreedSlideshowState();
}

class _DogBreedSlideshowState extends State<DogBreedSlideshow> {
  late Future<List<DogBreed>> breedsFuture;
  int currentIndex = 0;

  List<DogBreed> favorites = [];

  void addToFavorites(DogBreed breed) {
    if (!favorites.any((b) => b.name == breed.name)) {
      setState(() {
        favorites.add(breed);
      });
    }
  }

  void removeFromFavorites(DogBreed breed) {
    setState(() {
      favorites.removeWhere((b) => b.name == breed.name);
    });
  }

  void showFavorites(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            FavoritesPage(favorites: favorites, onRemove: removeFromFavorites),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    breedsFuture = fetchDogBreeds();
  }

  Future<List<DogBreed>> fetchDogBreeds() async {
    final url = Uri.parse('https://api.thedogapi.com/v1/breeds');
    final response = await http.get(url);
    if (response.statusCode == 200) {
      final List<dynamic> jsonData = json.decode(response.body);
      return jsonData.map((e) => DogBreed.fromJson(e)).toList();
    } else {
      throw Exception('Failed to load dog breeds');
    }
  }

  void showNext(List<DogBreed> breeds) {
    setState(() {
      currentIndex = (currentIndex + 1) % breeds.length;
    });
  }

  void showPrevious(List<DogBreed> breeds) {
    setState(() {
      currentIndex = (currentIndex - 1 + breeds.length) % breeds.length;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Races de chiens')),
    body: Container(
      color: const Color.fromARGB(255, 145, 100, 68),
      child: FutureBuilder<List<DogBreed>>(
        future: breedsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Erreur : ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Aucune race.'));
          }
          List<DogBreed> breeds = snapshot.data!;

          breeds.sort((a, b) => a.breedGroup.compareTo(b.breedGroup));
          final breed = breeds[currentIndex];

          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (breed.imageUrl.isNotEmpty)
                Image.network(breed.imageUrl, height: 200),
              Text(
                breed.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text('Caractère : ${breed.temperament}'),
              Text('Espérance de vie : ${breed.lifeSpan}'),
              Text('Groupe : ${breed.breedGroup}'),

              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () => showPrevious(breeds),
                    child: const Text('Précédent'),
                  ),
                  const SizedBox(width: 24),
                  ElevatedButton(
                    onPressed: () => showNext(breeds),
                    child: const Text('Suivant'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text('Race ${currentIndex + 1} / ${breeds.length}'),

              IconButton(
                icon: Icon(
                  favorites.any((b) => b.name == breed.name)
                      ? Icons.favorite
                      : Icons.favorite_border,
                  color: favorites.any((b) => b.name == breed.name)
                      ? const Color.fromARGB(255, 209, 68, 58)
                      : const Color.fromARGB(255, 235, 231, 231),
                  size: 32,
                ),
                tooltip: favorites.any((b) => b.name == breed.name)
                    ? 'Retirer des favoris'
                    : 'Ajouter aux favoris',
                onPressed: () {
                  setState(() {
                    if (favorites.any((b) => b.name == breed.name)) {
                      favorites.removeWhere((b) => b.name == breed.name);
                    } else {
                      favorites.add(breed);
                    }
                  });
                },
              ),

              ElevatedButton(
                onPressed: () => showFavorites(context),
                child: const Text('Voir mes favoris'),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class FavoritesPage extends StatelessWidget {
  final List<DogBreed> favorites;
  final Function(DogBreed) onRemove;

  const FavoritesPage({
    required this.favorites,
    required this.onRemove,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes races favorites')),
      body: ListView.builder(
        itemCount: favorites.length,
        itemBuilder: (context, index) {
          final breed = favorites[index];
          return ListTile(
            leading: breed.imageUrl.isNotEmpty
                ? Image.network(breed.imageUrl, width: 48, height: 48)
                : null,
            title: Text(breed.name),
            subtitle: Text(breed.temperament),

            trailing: IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () => onRemove(breed),
            ),
          );
        },
      ),
    );
  }
}
