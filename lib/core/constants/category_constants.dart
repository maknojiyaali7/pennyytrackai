// Default categories by type
class Categories {
  static const List<String> incomeCategories = [
    'Salary',
    'Business Income',
    'Freelance',
    'Investments',
    'Gifts',
    'Other Income'
  ];

  static const List<String> expenseCategories = [
    // Food & Dining (15%)
    'Groceries',
    'Restaurant',
    'Cafes',
    'Food Delivery',
    
    // Transportation (20%)
    'Fuel',
    'Public Transport',
    'Taxis/Ubers',
    'Vehicle Maintenance',
    'Car Insurance',
    'Parking',
    
    // Shopping (15%)
    'Clothing',
    'Electronics',
    'Household Items',
    'Sports Equipment',
    
    // Entertainment (10%)
    'Movies',
    'Streaming Services',
    'Books',
    'Games',
    'Concerts',
    
    // Personal Care (10%)
    'Personal Care',
    'Hair Salon',
    'Gym/Fitness',
    
    // Utilities & Bills (5%)
    'Electricity',
    'Water',
    'Internet',
    'Phone',
    'Rent/Mortgage',
    
    // Travel (5%)
    'Travel Booking',
    'Airfare',
    'Lodging',
    
    // Health (5%)
    'Medicine',
    'Healthcare',
    'Insurance',
    
    // Other (10%)
    'Education',
    'Charity',
    'Debt Repayment',
  ];

  /// Category icons/emojis for quick selection
  static const Map<String, String> categoryIcons = {
    'Salary': '💼',
    'Business Income': '📈',
    'Freelance': '💻',
    'Investments': '📊',
    'Gifts': '🎁',
    'Other Income': '✨',
    
    'Groceries': '🛒',
    'Restaurant': '🍽️',
    'Cafes': '☕',
    'Food Delivery': '🚀',
    
    'Fuel': '⛽',
    'Public Transport': '🚌',
    'Taxis/Ubers': '🚖',
    'Vehicle Maintenance': '🔧',
    'Car Insurance': '🛡️',
    'Parking': '🅿️',
    
    'Clothing': '👕',
    'Electronics': '📱',
    'Household Items': '🏠',
    'Sports Equipment': '🏋️',
    
    'Movies': '🎬',
    'Streaming Services': '📺',
    'Books': '📚',
    'Games': '🎮',
    'Concerts': '🎵',
    
    'Personal Care': '💈',
    'Hair Salon': '💇‍♀️',
    'Gym/Fitness': '🏋️‍♀️',
    
    'Electricity': '⚡',
    'Water': '💧',
    'Internet': '🌐',
    'Phone': '📞',
    'Rent/Mortgage': '🏘️',
    
    'Travel Booking': '✈️',
    'Airfare': '🛫',
    'Lodging': '🏨',
    
    'Medicine': '💊',
    'Healthcare': '🏥',
    'Insurance': '🛡️',
    
    'Education': '🎓',
    'Charity': '❤️',
    'Debt Repayment': '💳',
  };

  /// Default categories with default IDs (hash code based)
  static const Set<String> defaultCategories = {
    ...incomeCategories,
    ...expenseCategories,
  };

  static const Map<String, String> categoryColors = {
    'Business Income': '#8BC34A',
    'Freelance': '#CDDC39',
    'Investments': '#795548',
    'Gifts': '#FFC107',
    'Other Income': '#9E9E9E',

    // Food colors - reds and oranges
    'Groceries': '#FF5722',
    'Restaurant': '#E91E63',
    'Cafes': '#FF9800',
    'Food Delivery': '#F44336',

    // Transportation colors - purples and blues
    'Fuel': '#2196F3',
    'Public Transport': '#795548',
    'Taxis/Ubers': '#FF5722',
    'Vehicle Maintenance': '#607D8B',
    'Car Insurance': '#9E9E9E',
    'Parking': '#607D8B',

    // Shopping colors - pinks and teals
    'Clothing': '#E91E63',
    'Electronics': '#2196F3',
    'Household Items': '#FF5722',
    'Sports Equipment': '#4CAF50',

    // Entertainment colors - indigos and violet
    'Movies': '#9C27B0',
    'Streaming Services': '#673AB7',
    'Books': '#3F51B5',
    'Games': '#03A9F4',
    'Concerts': '#E91E63',

    // Personal Care colors - cyan and teal
    'Personal Care': '#00BCD4',
    'Hair Salon': '#8BC34A',
    'Gym/Fitness': '#4CAF50',

    // Utilities colors - amber and orange
    'Electricity': '#FFC107',
    'Water': '#2196F3',
    'Internet': '#607D8B',
    'Phone': '#9E9E9E',
    'Rent/Mortgage': '#795548',

    // Travel colors - cyan and azure
    'Travel Booking': '#00BCD4',
    'Airfare': '#2196F3',
    'Lodging': '#03A9F4',

    // Health colors - red and pink
    'Medicine': '#F44336',
    'Healthcare': '#E91E63',
    'Insurance': '#FF5722',

    // Other gray colors
    'Education': '#607D8B',
    'Charity': '#4CAF50',
    'Debt Repayment': '#9E9E9E',
  };
}

// Budget allocation guidelines (percentage-based)
class BudgetGuidelines {
  static const double emergencyFundPct = 3.0; // 3-6 months of expenses
  static const double retirementSavingsPct = 15.0; // 15% of income
  static const double investmentPct = 20.0;
  
  /// Monthly expense categories
  static const Map<String, double> defaultExpenseAllocations = {
    'Groceries': 15.0,
    'Fuel': 8.0,
    'Public Transport': 5.0,
    'Restaurant': 8.0,
    'Shopping': 12.0,
    'Utilities': 7.0,
    'Rent/Mortgage': 30.0,
    'Entertainment': 5.0,
    'Personal Care': 4.0,
    'Other': 6.0,
  };
}

class SavingsGuidelines {
  static const Map<String, double> defaultIncomeAllocations = {
    'Emergency Fund': 20.0,
    'Retirement': 15.0,
    'Investments': 10.0,
    'Vacation': 5.0,
    'General Savings': 10.0,
  };
}
