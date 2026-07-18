import '../error/failures.dart';

// Using a standard Result/Either structure. In standard Flutter Clean Architecture,
// Either<Failure, Type> is common. Let's build a lightweight Result type to represent
// either a Failure or a Success value without forcing external FP libraries.
class Result<L extends Failure, R> {
  final L? _failure;
  final R? _success;

  Result._(this._failure, this._success);

  factory Result.failure(L failure) => Result._(failure, null);
  factory Result.success(R success) => Result._(null, success);

  bool get isFailure => _failure != null;
  bool get isSuccess => _success != null;

  L get failure => _failure as L;
  R get success => _success as R;

  T fold<T>(T Function(L failure) onLeft, T Function(R success) onRight) {
    if (isFailure) {
      return onLeft(_failure as L);
    } else {
      return onRight(_success as R);
    }
  }
}

abstract class UseCase<Type, Params> {
  Future<Result<Failure, Type>> call(Params params);
}

class NoParams {}
