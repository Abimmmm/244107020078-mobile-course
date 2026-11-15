import '../../../../core/failures.dart';
import '../repositories/ai_repository.dart';

/// Aturan bisnis pemakaian AI: validasi input dan menerjemahkan error
/// infrastruktur menjadi [Failure] yang aman ditampilkan ke pengguna.
class AskAi {
  const AskAi(this._repository);

  final AiRepository _repository;

  Future<({String? answer, Failure? failure})> call(String question) async {
    final normalized = question.trim();

    if (normalized.isEmpty) {
      return (
        answer: null,
        failure: const ValidationFailure('Pertanyaan tidak boleh kosong.'),
      );
    }

    try {
      final answer = await _repository.ask(normalized);
      return (answer: answer, failure: null);
    } on FailureException catch (error) {
      return (answer: null, failure: error.failure);
    } catch (_) {
      return (
        answer: null,
        failure: const NetworkFailure(
          'Layanan AI tidak dapat dihubungi. Coba lagi nanti.',
        ),
      );
    }
  }
}
