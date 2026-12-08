class Meal {
  final int id;
  final String foodName;
  final int quantityGrams;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final DateTime loggedAt;

  Meal({
    required this.id,
    required this.foodName,
    required this.quantityGrams,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.loggedAt,
  });

  factory Meal.fromJson(Map<String, dynamic> json) {
    return Meal(
      id: json['id'],
      foodName: json['food_name'],
      quantityGrams: json['quantity_grams'],
      calories: (json['calories'] as num).toDouble(),
      protein: (json['protein'] as num).toDouble(),
      carbs: (json['carbs'] as num).toDouble(),
      fat: (json['fat'] as num).toDouble(),
      loggedAt: DateTime.parse(json['logged_at']),
    );
  }
}
