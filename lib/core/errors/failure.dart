/// Central error model — har network/database failure isi roop mein aata hai.
sealed class Failure {
  const Failure(this.message);
  final String message;
}

class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'Internet nahi mil raha. Dobara try karo.',
  ]);
}

class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Server se jawab nahi aaya.']);
}

class ParseFailure extends Failure {
  const ParseFailure([super.message = 'Data samajh nahi aaya.']);
}

class StorageFailure extends Failure {
  const StorageFailure([super.message = 'Phone storage mein dikkat hai.']);
}
