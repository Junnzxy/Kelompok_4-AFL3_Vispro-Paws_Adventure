/// Hasil sebuah operasi: [Ok] (berhasil) atau [Err] (gagal dengan pesan).
/// Dipakai dari Repository/UseCase ke ViewModel agar exception
/// tidak pernah sampai ke View (NFR-ARS-09).
sealed class Result<T> {
  const Result();

  const factory Result.ok(T value) = Ok<T>;
  const factory Result.err(String message) = Err<T>;
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.message);
  final String message;
}
