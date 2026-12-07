class PetRules {
  PetRules._();

  //default
  static const int initialHour = 0;
  static const int initialHunger = 20;
  static const int initialHappiness = 80;
  static const int initialEnergy = 80;
  static const int initialAge = 0;
  static const int initialCp = 0;

  static const int minStat = 0;
  static const int maxStat = 100;
  static const int maxPets = 3;
  static const int minPetNameLength = 1;
  static const int maxPetNameLength = 12;
  static const int hoursPerDay = 24;
  static const int dailyAllowanceCoins = 20;

  // Perubahan stat tiap 1 jam
  static const int homeHunger = 10;
  static const int homeHappiness = -5;
  static const int homeEnergy = -5;

  static const int sleepEnergy = 20;
  static const int sleepHunger = 5;

  static const int expeditionHunger = 5;

  //status dan stage
  static const int sickHungerLimit = 80;
  static const int sickHappinessLimit = 10;
  static const int hungryHungerLimit = 50;
  static const int tiredEnergyLimit= 20;
  static const int maxSickHoursBeforeRunAway = 24;

  static const int teenMinAge = 24;
  static const int adultMinAge = 72;
  static const int adultMinCp = 30;

  //Play, Sleep, Feed, dan Adopt
  static const int playHappinessGain = 15;
  static const int playHappinessGainWithBall = 25;
  static const int playEnergyCost = 10;
  static const int playHungerGain = 5;
  static const int playMinEnergy = 15;
  static const int playCoinsBaby = 3;
  static const int playCoinsTeen = 5;
  static const int playCoinsAdult = 8;

  static const int sleepDurationHours = 3;
  static const int sleepMaxAllowedEnergy = 90;

  static const int feedFullHungerThreshold = 10;
  static const int biskuitHungerReduction = 15;
  static const int ikanBakarHungerReduction = 35;
  static const int obatHungerReduction = 30;
  static const int obatHappinessGain = 30;
  static const int vitaminEnergyGain = 40;

  static const int carePointGain = 1;
  static const int adoptCost = 150;

  //TW-04 & TW-10
  static const int playStreakTarget = 3;
  static const int playStreakBonusCoins = 10;
  static const int forcedSleepDurationHours = 3;
}