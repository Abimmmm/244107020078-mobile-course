/// Kontrak layanan AI. Implementasi konkret (Gemini/HTTP) berada di data layer.
abstract class AiRepository {
  Future<String> ask(String prompt);
}
