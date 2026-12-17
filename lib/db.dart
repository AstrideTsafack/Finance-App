import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class Account {
  late final String name;
  late final String holder;
  late final double initialBalance;
  late final bool isDefault;

  Account({
    required this.name,
    required this.holder,
    required this.initialBalance,
    this.isDefault = false,
  });

  // Convert a Account into a Map. The keys must correspond to the names of the
  // columns in the database.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'holder': holder,
      'initialBalance': initialBalance,
      'isDefault': isDefault ? 1 : 0,
    };
  }

  factory Account.fromMap(Map<String, dynamic> map) {
    // TODO: actually check for sensible values?
    return Account(
      name: map['name'],
      holder: map['holder'],
      initialBalance: map['initialBalance'],
      isDefault: map["default"] == 1,
    );
  }
}

class Expense {
  final int id;
  final String title;
  final DateTime date;
  final String type;
  final bool isImpulse;
  final double amount;
  final String emotion;
  final String repeatingFrom;
  final String repeatingTill;
  final String repeatingIntervall;
  final String accountName;

  Expense({
    required this.id,
    required this.title,
    required this.date,
    required this.type,
    required this.isImpulse,
    required this.amount,
    required this.emotion,
    required this.repeatingFrom,
    required this.repeatingTill,
    required this.repeatingIntervall,
    required this.accountName,
  });

  // Convert a Expense into a Map. The keys must correspond to the names of the
  // columns in the database.
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'date': date.toIso8601String(),
      'type': type,
      'isImpulse': isImpulse,
      'amount': amount,
      'emotion': emotion,
      'repeatingFrom': repeatingFrom,
      'repeatingTill': repeatingTill,
      'repeatingIntervall': repeatingIntervall,
      'accountName': accountName,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    // TODO: actually check for sensible values?
    return Expense(
      id: map["id"],
      title: map["title"],
      date: DateTime.parse(map['date']),
      type: map["type"],
      isImpulse: map["isImpulse"] == 1,
      amount: map["amount"],
      emotion: map["emotion"],
      repeatingFrom: map["repeatingFrom"],
      repeatingTill: map["repeatingTill"],
      repeatingIntervall: map["repeatingIntervall"],
      accountName: map["accountName"],
    );
  }
}

class DbProvider {
  static final DbProvider _instance = DbProvider._internal();
  static DbProvider get instance => _instance;

  static Database? _database;

  DbProvider._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await openDb();
    return _database!;
  }

  Future<Database> openDb() async {
    var path = join(await getDatabasesPath(), 'database.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute("""
          CREATE TABLE account(
              name VARCHAR PRIMARY KEY,
              holder VARCHAR not null,
              initialBalance FLOAT not null,
              isDefault INTEGER default 0
          );
          """);
        await db.execute("""
          CREATE TABLE expense(
              id INTEGER PRIMARY KEY autoincrement,
              -- User-understandable title
              title VARCHAR not null,
              date datetime not null,
              -- What kind of expense - groceries, impulse, dining out, rent
              type VARCHAR not null,
              isImpulse INTEGER default 0,
              amount DOUBLE not null,
              -- What emotions did you feel before the purchase
              emotion VARCHAR not null,
              -- Does this expense repeat at a specific intervall
              repeatingFrom VARCHAR,
              repeatingTill VARCHAR,
              repeatingIntervall VARCHAR,
              accountName VARCHAR not null REFERENCES account(name)
               ON DELETE CASCADE
               ON UPDATE CASCADE
          );
        """);
      },
    );
  }

  Future<bool> checkAccountExists() async {
    var database = await this.database;
    try {
      var res = await database.query('account', limit: 1);
      return res.isNotEmpty;
    } catch (e) {
      print('Error inserting account: $e');
      return false;
    }
  }

  Future<bool> addAccount(Account account) async {
    var database = await this.database;
    try {
      await database.insert('account', account.toMap());
    } catch (e) {
      print('Error inserting account: $e');
      return false;
    }
    return true;
  }

  Future<Account?> getAccount(String name) async {
    var database = await this.database;

    try {
      var accounts = await database.query(
        'account',
        where: 'name = ?',
        whereArgs: [name],
      );

      return Account.fromMap(accounts.first);
    } catch (e) {
      print('Error getting account: $e');
      return null;
    }
  }

  Future<Account?> getDefaultAccount() async {
    var database = await this.database;

    try {
      var accounts = await database.query('account', where: 'isDefault = 1');

      return Account.fromMap(accounts.first);
    } catch (e) {
      print('Error getting account: $e');
      return null;
    }
  }

  Future<List<Account>?> getAllAccounts() async {
    var database = await instance.database;

    try {
      var accounts = await database.query('account');

      return accounts.map(Account.fromMap).toList();
    } catch (e) {
      print('Error getting accounts: $e');
      return null;
    }
  }

  Future<bool> updateAccountByName(String oldName, Account updated) async {
    final database = await instance.database;

    try {
      final updateCount = await database.update(
        'account',
        updated.toMap(),
        where: 'name = ?',
        whereArgs: [oldName],
      );
      return updateCount > 0;
    } catch (e) {
      print('Error updating account: $e');
      return false;
    }
  }

  Future<bool> deleteAccount(Account account) async {
    var database = await instance.database;

    try {
      var updateCount = await database.delete(
        'account',
        where: 'name = ?',
        whereArgs: [account.name],
      );

      return updateCount > 0;
    } catch (e) {
      print('Error deleting account: $e');
      return false;
    }
  }

  Future<bool> addExpense({
    required String title,
    required DateTime date,
    required String type,
    required bool isImpulse,
    required double amount,
    required String emotion,
    required String repeatingFrom,
    required String repeatingTill,
    required String repeatingIntervall,

    required String accountName,
  }) async {
    var database = await this.database;
    try {
      await database.insert('expense', {
        "title": title,
        "date": date.toIso8601String(),
        "type": type,
        "isImpulse": isImpulse ? 1 : 0,
        "amount": amount,
        "emotion": emotion,
        "repeatingFrom": repeatingFrom,
        "repeatingTill": repeatingTill,
        "repeatingIntervall": repeatingIntervall,
        "accountName": accountName,
      });
    } catch (e) {
      print('Error inserting expense: $e');
      return false;
    }
    return true;
  }

  Future<Expense?> getExpense(int id) async {
    var database = await this.database;

    try {
      var expenses = await database.query(
        'expense',
        where: 'id = ?',
        whereArgs: [id],
      );

      return Expense.fromMap(expenses.first);
    } catch (e) {
      print('Error getting expense: $e');
      return null;
    }
  }

  Future<List<Expense>?> getExpenseByDate(DateTime day) async {
    DateTime startOfDay = DateTime(day.year, day.month, day.day);
    DateTime endOfDay = DateTime(day.year, day.month, day.day, 23, 59, 59, 999);

    var database = await this.database;

    try {
      var expenses = await database.query(
        'expense',
        where: 'date > ? and date < ?',
        whereArgs: [startOfDay.toIso8601String(), endOfDay.toIso8601String()],
      );

      return expenses.map(Expense.fromMap).toList();
    } catch (e) {
      print('Error getting expenses from date: $e');
      return null;
    }
  }

  Future<List<Expense>?> getAllExpenses() async {
    var database = await instance.database;

    try {
      var expenses = await database.query('expense');

      return expenses.map(Expense.fromMap).toList();
    } catch (e) {
      print('Error getting expenses: $e');
      return null;
    }
  }

  /// Also filters out expenses with no type
  Future<List<(String, int)>?> getExpenseByDateGroupedByType(
    DateTime day,
  ) async {
    DateTime startOfDay = DateTime(day.year, day.month, day.day);
    DateTime endOfDay = DateTime(day.year, day.month, day.day, 23, 59, 59, 999);

    var database = await this.database;

    try {
      var expenses = await database.query(
        'expense',
        columns: ["type", "Count(type) as amount"],
        where: 'type != \'\' and date > ? and date < ?',
        whereArgs: [startOfDay.toIso8601String(), endOfDay.toIso8601String()],
        groupBy: "type",
      );

      List<(String, int)> typeAmounts = [];

      for (Map<dynamic, dynamic> expense in expenses) {
        typeAmounts.add((expense["type"], expense["amount"]));
      }

      return typeAmounts;
    } catch (e) {
      print('Error getting expenses from date: $e');
      return null;
    }
  }

  Future<List<Expense>?> getAllExpensesFromAccount(String accountName) async {
    var database = await instance.database;

    try {
      var expenses = await database.query(
        'expense',
        where: 'accountName = ?',
        whereArgs: [accountName],
      );

      return expenses.map(Expense.fromMap).toList();
    } catch (e) {
      print('Error getting expenses from account: $e');
      return null;
    }
  }

  Future<bool> updateExpense(Expense expense) async {
    var database = await instance.database;

    try {
      var updateCount = await database.update(
        'expense',
        expense.toMap(),
        where: 'id = ?',
        whereArgs: [expense.id],
      );

      return updateCount > 0;
    } catch (e) {
      print('Error updating expense: $e');
      return false;
    }
  }

  Future<bool> deleteExpense(Expense expense) async {
    var database = await instance.database;

    try {
      var updateCount = await database.delete(
        'expense',
        where: 'id = ?',
        whereArgs: [expense.id],
      );

      return updateCount > 0;
    } catch (e) {
      print('Error deleting expense: $e');
      return false;
    }
  }
}
