import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meals/models/meal.dart';
import 'package:meals/providers/favorites_provider.dart';
import 'package:meals/providers/filters_provider.dart';
import 'package:meals/widgets/meal_item_trait.dart';
import 'package:transparent_image/transparent_image.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class MealItem extends ConsumerWidget {
  const MealItem({super.key, required this.meal, required this.onSelectMeal});

  final Meal meal;

  final void Function(Meal meal) onSelectMeal;

  String get complexityText {
    return meal.complexity.name[0].toUpperCase() +
        meal.complexity.name.substring(1);
  }

  String get affordabilityText {
    return meal.affordability.name[0].toUpperCase() +
        meal.affordability.name.substring(1);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var hasDietary = meal.isGlutenFree ||
        meal.isLactoseFree ||
        meal.isVegan ||
        meal.isVegetarian;
    final favoriteMeals = ref.watch(favoriteMealsProvider);

    bool isFavorite = favoriteMeals.contains(meal);

    return Card(
      margin: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      clipBehavior: Clip.hardEdge,
      elevation: 2,
      child: InkWell(
        onTap: () {
          onSelectMeal(meal);
        },
        child: Stack(
          children: [
            Hero(
              tag: meal.id,
              child: FadeInImage(
                placeholder: MemoryImage(kTransparentImage),
                image: NetworkImage(meal.imageUrl),
                fit: BoxFit.cover,
                height: 200,
                width: double.infinity,
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                color: Colors.black54,
                padding: EdgeInsets.all(hasDietary ? 10.0 : 0),
                child: Row(
                  children: [
                    if (meal.isGlutenFree)
                      Row(
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Icon(
                                FontAwesomeIcons.wheatAwn,
                                color: Colors.amber[700],
                              ),
                              Icon(
                                FontAwesomeIcons.ban,
                                color: Colors.red.withOpacity(0.6),
                                size: 22,
                              ),
                            ],
                          ),
                          SizedBox(width: meal.isLactoseFree ? 9.0 : 4.0),
                        ],
                      ),

                    if (meal.isLactoseFree)
                      Row(
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Icon(
                                FontAwesomeIcons.bottleDroplet,
                                color: Colors.blueGrey,
                              ),
                              Icon(
                                FontAwesomeIcons.ban,
                                color: Colors.red.withOpacity(0.6),
                                size: 22,
                              ),
                            ],
                          ),
                          SizedBox(width: 4),
                        ],
                      ),

                    if (meal.isVegan)
                      Row(
                        children: [
                          Icon(Icons.eco, color: Colors.green, size: 30.0),
                          SizedBox(width: 4),
                        ],
                      ),

                    if (meal.isVegetarian)
                      Row(
                        children: [
                          Icon(Icons.spa, color: Colors.green, size: 28),
                          SizedBox(width: 4),
                        ],
                      ),

                    Spacer(),

                    if (isFavorite)
                      Row(children: [Icon(Icons.star), SizedBox(width: 4)]),
                  ],
                ),
              ),
            ),

            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                color: Colors.black54,
                padding: const EdgeInsets.symmetric(
                  vertical: 6,
                  horizontal: 44,
                ),
                child: Column(
                  children: [
                    Text(
                      meal.title,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        MealItemTrait(
                          icon: Icons.schedule,
                          label: '${meal.duration} min',
                        ),
                        const SizedBox(width: 12),
                        MealItemTrait(icon: Icons.work, label: complexityText),
                        const SizedBox(width: 12),
                        MealItemTrait(
                          icon: Icons.attach_money,
                          label: affordabilityText,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
