import 'package:supabase_flutter/supabase_flutter.dart';

// Global Supabase client instance
late SupabaseClient supabase;

// Initialize Supabase
Future<void> initializeDatabase() async {
  // Supabase is initialized in main.dart
  supabase = Supabase.instance.client;
}