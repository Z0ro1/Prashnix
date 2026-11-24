import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static Future<void> initialize() async {
    try {
      await dotenv.load(fileName: ".env");
    } catch (_) {
      // Fallback gracefully if asset cannot be read from disk on startup
    }

    final supabaseUrl = dotenv.env['SUPABASE_URL'] ?? 'https://prozvqaezvmmgtrhppym.supabase.co';
    final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'] ?? 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InByb3p2cWFlenZtbWd0cmhwcHltIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTA4NTI5MzIsImV4cCI6MjEwNjQyODkzMn0.4_nlA9SGwpV2z95A4AQOb-J7RvIap4r4uVf8lLa9XXA';

    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
