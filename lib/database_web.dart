import 'package:sembast_web/sembast_web.dart';

Future<Database> openLibrary() =>
    databaseFactoryWeb.openDatabase('sefaria-library');
