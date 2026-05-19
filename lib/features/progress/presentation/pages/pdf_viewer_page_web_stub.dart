// Stub file for web platform
// On web, path_provider is not available, so we provide empty stubs

import 'dart:io';

class Directory {
  final String path;
  Directory(this.path);
  
  Future<bool> exists() async => false;
  Future<Directory> create({bool recursive = false}) async => this;
}

Future<Directory> getTemporaryDirectory() async {
  throw UnsupportedError('getTemporaryDirectory is not supported on web');
}
