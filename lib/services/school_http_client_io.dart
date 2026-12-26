import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'school_site.dart';

/// A client that can also read the innovation project system.
///
/// That server sends `Content-Security-Policy : …`. The space before the colon
/// is not allowed; browsers ignore the line, Dart gives up on the connection.
http.Client createSchoolHttpClient() => _SchoolHttpClient();

class _SchoolHttpClient extends http.BaseClient {
  final http.Client _strict = http.Client();
  final http.Client _lenient = createLenientHttpClient();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      (request.url.host == SchoolSite.innovation.root.host ? _lenient : _strict)
          .send(request);

  @override
  void close() {
    _strict.close();
    _lenient.close();
  }
}

@visibleForTesting
http.Client createLenientHttpClient() => IOClient(
      HttpClient()
        ..findProxy = ((_) => 'DIRECT')
        ..connectionFactory = (uri, _, _) async {
          final ConnectionTask<Socket> task = uri.scheme == 'https'
              ? await SecureSocket.startConnect(uri.host, uri.port)
              : await Socket.startConnect(uri.host, uri.port);
          return ConnectionTask.fromSocket(
            task.socket.then(_RepairedSocket.new),
            task.cancel,
          );
        },
    );

/// Turns the misplaced space into a dash while the bytes pass through, which
/// makes it a valid header that nobody asks for.
@visibleForTesting
Stream<Uint8List> repairHeaders(Stream<Uint8List> bytes) {
  final line = ascii.encode('\nContent-Security-Policy');
  const space = 0x20;
  const dash = 0x2d;
  var matched = 0;
  return bytes.map((chunk) {
    Uint8List? repaired;
    for (var i = 0; i < chunk.length; i++) {
      final byte = chunk[i];
      if (matched == line.length) {
        if (byte == space) (repaired ??= Uint8List.fromList(chunk))[i] = dash;
        matched = 0;
      }
      // A line break only starts the text, so no part of it can overlap.
      matched = byte == line[matched] ? matched + 1 : (byte == line[0] ? 1 : 0);
    }
    return repaired ?? chunk;
  });
}

/// A socket whose incoming bytes went through [repairHeaders].
class _RepairedSocket extends StreamView<Uint8List> implements Socket {
  _RepairedSocket(this._socket) : super(repairHeaders(_socket));

  final Socket _socket;

  @override
  Encoding get encoding => _socket.encoding;
  @override
  set encoding(Encoding value) => _socket.encoding = value;
  @override
  InternetAddress get address => _socket.address;
  @override
  InternetAddress get remoteAddress => _socket.remoteAddress;
  @override
  int get port => _socket.port;
  @override
  int get remotePort => _socket.remotePort;
  @override
  Future<void> get done => _socket.done;

  @override
  void add(List<int> data) => _socket.add(data);
  @override
  void addError(Object error, [StackTrace? stackTrace]) =>
      _socket.addError(error, stackTrace);
  @override
  Future<void> addStream(Stream<List<int>> stream) => _socket.addStream(stream);
  @override
  void write(Object? object) => _socket.write(object);
  @override
  void writeAll(Iterable<Object?> objects, [String separator = '']) =>
      _socket.writeAll(objects, separator);
  @override
  void writeln([Object? object = '']) => _socket.writeln(object);
  @override
  void writeCharCode(int charCode) => _socket.writeCharCode(charCode);

  @override
  Future<void> flush() => _socket.flush();
  @override
  Future<void> close() => _socket.close();
  @override
  void destroy() => _socket.destroy();

  @override
  bool setOption(SocketOption option, bool enabled) =>
      _socket.setOption(option, enabled);
  @override
  Uint8List getRawOption(RawSocketOption option) =>
      _socket.getRawOption(option);
  @override
  void setRawOption(RawSocketOption option) => _socket.setRawOption(option);
}
