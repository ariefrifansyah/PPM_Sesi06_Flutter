import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/post.dart';

class PostException implements Exception {
  const PostException(this.message);

  final String message;
}

String messageFrom(Object error) {
  if (error is PostException) return error.message;
  return 'Terjadi kesalahan tak terduga.';
}

class PostService {
  PostService({http.Client? client}) : _client = client ?? http.Client();

  static const _baseUrl = 'https://jsonplaceholder.typicode.com';
  static const _timeout = Duration(seconds: 10);
  static const _defaultUserId = 1;
  static const _invalidDataError = PostException(
    'Data dari server tidak valid.',
  );
  static const _networkError = PostException(
    'Gagal terhubung ke server. Periksa koneksi internet Anda.',
  );

  static const _titles = [
    'Pengumuman libur nasional',
    'Jadwal pemeliharaan server',
    'Info beasiswa 2026',
    'Pembaruan layanan publik',
    'Pendaftaran KTP online dibuka',
    'Pelatihan literasi digital',
    'Perubahan jam operasional kantor',
    'Program vaksinasi di kelurahan',
    'Informasi pajak tahunan',
    'Lomba karya tulis pelajar',
  ];

  static const _bodies = [
    'Kantor pelayanan publik tutup pada tanggal merah. Layanan online tetap tersedia.',
    'Layanan akan berhenti sementara pukul 22.00 hingga 02.00 untuk pemeliharaan.',
    'Pendaftaran beasiswa dibuka mulai awal bulan depan melalui situs resmi.',
    'Sejumlah layanan publik kini bisa diakses lewat aplikasi mulai hari ini.',
    'Warga dapat mendaftar KTP secara daring tanpa harus datang ke kantor.',
    'Pelatihan gratis tentang keamanan internet untuk masyarakat umum.',
    'Mulai bulan ini jam operasional kantor berubah menjadi pukul 08.00 hingga 15.00.',
    'Jadwal vaksinasi tahap berikutnya diumumkan di balai kelurahan masing-masing.',
    'Batas waktu pelaporan SPT tahunan jatuh pada akhir bulan Maret.',
    'Lomba karya tulis terbuka untuk pelajar SMA sederajat di seluruh Indonesia.',
  ];

  static const _commentNames = [
    'Ahmad Rizky',
    'Siti Nurhaliza',
    'Budi Santoso',
    'Dewi Lestari',
    'Agus Pratama',
  ];

  static const _commentTexts = [
    'Terima kasih infonya, sangat membantu.',
    'Apakah jadwal ini berlaku untuk cabang luar kota?',
    'Mohon informasinya diperbarui jika ada perubahan.',
    'Sudah saya coba, prosesnya lancar.',
    'Kapan pengumuman berikutnya akan dirilis?',
  ];

  static final List<Post> _createdPosts = [];

  final http.Client _client;

  Future<List<Post>> fetchPosts() async {
    final uri = Uri.parse('$_baseUrl/posts');
    final response = await _send(() => _client.get(uri));
    _ensureSuccess(response);

    final remotePosts = _decodeList(response.body)
        .map(Post.fromJson)
        .map(_localizePost)
        .toList();

    return [..._createdPosts, ...remotePosts];
  }

  Future<Post> fetchPost(int postId) async {
    for (final post in _createdPosts) {
      if (post.id == postId) {
        return post;
      }
    }

    final uri = Uri.parse('$_baseUrl/posts/$postId');
    final response = await _send(() => _client.get(uri));
    _ensureSuccess(response);

    return _localizePost(Post.fromJson(_decodeMap(response.body)));
  }

  Future<List<Comment>> fetchComments(int postId) async {
    if (_createdPosts.any((post) => post.id == postId)) {
      return <Comment>[];
    }

    final uri = Uri.parse('$_baseUrl/posts/$postId/comments');
    final response = await _send(() => _client.get(uri));
    _ensureSuccess(response);

    return _decodeList(response.body)
        .map(Comment.fromJson)
        .map(_localizeComment)
        .toList();
  }

  Future<Post> createPost({
    required String title,
    required String body,
  }) async {
    final uri = Uri.parse('$_baseUrl/posts');
    final payload = jsonEncode({
      'userId': _defaultUserId,
      'title': title,
      'body': body,
    });

    final response = await _send(
      () => _client.post(
        uri,
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: payload,
      ),
    );
    _ensureSuccess(response);

    final createdId = 100 + _createdPosts.length + 1;
    final newPost = Post(
      id: createdId,
      userId: _defaultUserId,
      title: title,
      body: body,
    );
    _createdPosts.insert(0, newPost);

    return newPost;
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on SocketException {
      throw _networkError;
    } on http.ClientException {
      throw _networkError;
    } on TimeoutException {
      throw _networkError;
    }
  }

  void _ensureSuccess(http.Response response) {
    final code = response.statusCode;
    if (code < 200 || code >= 300) {
      throw PostException('Server merespons dengan kode $code.');
    }
  }

  Post _localizePost(Post post) {
    final index = (post.id - 1) % _titles.length;
    return Post(
      id: post.id,
      userId: post.userId,
      title: _titles[index],
      body: _bodies[index],
    );
  }

  Comment _localizeComment(Comment comment) {
    final index = (comment.id - 1) % _commentTexts.length;
    return Comment(
      id: comment.id,
      name: _commentNames[index % _commentNames.length],
      email: comment.email,
      body: _commentTexts[index],
    );
  }

  List<Map<String, dynamic>> _decodeList(String body) {
    final decoded = _decode(body);
    if (decoded is! List) throw _invalidDataError;
    return decoded.cast<Map<String, dynamic>>();
  }

  Map<String, dynamic> _decodeMap(String body) {
    final decoded = _decode(body);
    if (decoded is! Map<String, dynamic>) throw _invalidDataError;
    return decoded;
  }

  dynamic _decode(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      throw _invalidDataError;
    }
  }
}