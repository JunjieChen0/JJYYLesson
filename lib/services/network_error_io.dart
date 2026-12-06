import 'dart:io';

bool isIoNetworkError(Object error) =>
    error is SocketException ||
    error is TlsException ||
    error is HttpException ||
    error is WebSocketException ||
    (error is IOException &&
        error is! FileSystemException &&
        error is! ProcessException);
