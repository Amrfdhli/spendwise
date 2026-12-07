import 'package:flutter/material.dart';

import '../db/app_db.dart';

/// Simple holder so screens can reach the DB without a DI framework.
class AppDbHolder {
  static final db = AppDb.instance;
}
