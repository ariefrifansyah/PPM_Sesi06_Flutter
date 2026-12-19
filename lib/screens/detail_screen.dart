import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../models/post.dart';
import '../services/post_service.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.postId});

  final int postId;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailData {
  const _DetailData({required this.post, required this.comments});

  final Post post;
  final List<Comment> comments;
}

class _DetailScreenState extends State<DetailScreen> {
  final PostService _postService = PostService();
  final Connectivity _connectivity = Connectivity();
  late Future<_DetailData> _detailFuture;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _isOnline = true;

  @override
  void initState() {
    super.initState();
    _detailFuture = _loadDetail();
    _connectivity.checkConnectivity().then(_applyConnection);
    _connectivitySubscription =
        _connectivity.onConnectivityChanged.listen(_applyConnection);
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  void _applyConnection(List<ConnectivityResult> results) {
    if (!mounted) return;

    final isOnline = hasConnection(results);
    final wasOnline = _isOnline;
    setState(() => _isOnline = isOnline);

    if (isOnline && !wasOnline) _retry();
  }

  Future<_DetailData> _loadDetail() async {
    final results = await Future.wait<Object>([
      _postService.fetchPost(widget.postId),
      _postService.fetchComments(widget.postId),
    ]);
    return _DetailData(
      post: results[0] as Post,
      comments: results[1] as List<Comment>,
    );
  }

  void _retry() {
    setState(() => _detailFuture = _loadDetail());
  }

  Widget _buildBody(BuildContext context, AsyncSnapshot<_DetailData> snapshot) {
    final Widget content;
    final String stateKey;

    if (!_isOnline) {
      stateKey = 'offline';
      content = ErrorView(
        title: offlineTitle,
        message: offlineMessage,
        onRetry: _retry,
      );
    } else if (snapshot.hasError) {
      stateKey = 'error';
      content = ErrorView(
        title: 'Gagal memuat pengumuman',
        message: messageFrom(snapshot.error!),
        onRetry: _retry,
      );
    } else if (!snapshot.hasData) {
      stateKey = 'loading';
      content = const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    } else {
      stateKey = 'content';
      content = _DetailContent(data: snapshot.data!);
    }

    return AnimatedSwitcher(
      duration: AppMotion.medium,
      switchInCurve: AppMotion.curve,
      child: KeyedSubtree(key: ValueKey(stateKey), child: content),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail')),
      body: FutureBuilder<_DetailData>(
        future: _detailFuture,
        builder: _buildBody,
      ),
    );
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({required this.data});

  final _DetailData data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final post = data.post;
    final comments = data.comments;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FadeSlideIn(
          index: 0,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Hero(
                  tag: postTitleHeroTag(post.id),
                  child: Material(
                    color: Colors.transparent,
                    child: Text(
                      post.title,
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  post.body,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Komentar',
          style: textTheme.titleSmall?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        if (comments.isEmpty)
          const Text(
            'Belum ada komentar.',
            style: TextStyle(color: AppColors.textSecondary),
          )
        else
          for (var i = 0; i < comments.length; i++)
            FadeSlideIn(
              key: ValueKey(comments[i].id),
              index: i + 1,
              child: _CommentCard(comment: comments[i]),
            ),
      ],
    );
  }
}

class _CommentCard extends StatelessWidget {
  const _CommentCard({required this.comment});

  final Comment comment;

  @override
  Widget build(BuildContext context) {
    final initial = comment.name.isNotEmpty ? comment.name[0] : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.primaryTint,
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  comment.name,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  comment.body,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}