import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../models/post.dart';
import '../services/post_service.dart';
import 'add_post_screen.dart';
import 'detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PostService _postService = PostService();
  final Connectivity _connectivity = Connectivity();
  final TextEditingController _searchController = TextEditingController();
  late Future<List<Post>> _postsFuture;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _isOnline = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _postsFuture = _postService.fetchPosts();
    _connectivity.checkConnectivity().then(_applyConnection);
    _connectivitySubscription =
        _connectivity.onConnectivityChanged.listen(_applyConnection);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  void _applyConnection(List<ConnectivityResult> results) {
    if (!mounted) return;

    final isOnline = hasConnection(results);
    final wasOnline = _isOnline;
    setState(() => _isOnline = isOnline);

    if (isOnline && !wasOnline) _reload();
  }

  Future<void> _reload() async {
    final future = _postService.fetchPosts();
    setState(() => _postsFuture = future);
    await future.catchError((_) => <Post>[]);
  }

  Future<void> _openAddPost() async {
    if (!_isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(offlineMessage)),
      );
      return;
    }

    final isCreated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddPostScreen()),
    );

    if (isCreated != true || !mounted) return;

    _reload();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pengumuman berhasil dibuat')),
    );
  }

  void _openDetail(Post post) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailScreen(postId: post.id)),
    );
  }

  Widget _buildBody(BuildContext context, AsyncSnapshot<List<Post>> snapshot) {
    final Widget content;
    final String stateKey;

    if (!_isOnline) {
      stateKey = 'offline';
      content = ErrorView(
        title: offlineTitle,
        message: offlineMessage,
        onRetry: _reload,
      );
    } else if (snapshot.hasError) {
      stateKey = 'error';
      content = ErrorView(
        title: 'Gagal memuat pengumuman',
        message: messageFrom(snapshot.error!),
        onRetry: _reload,
      );
    } else if (!snapshot.hasData) {
      stateKey = 'loading';
      content = const _LoadingView();
    } else {
      stateKey = 'content';
      final query = _searchQuery.toLowerCase();
      final filteredPosts = snapshot.data!.where((post) {
        if (query.isEmpty) return true;
        return post.title.toLowerCase().contains(query) ||
            post.body.toLowerCase().contains(query);
      }).toList();

      content = Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value.trim()),
              decoration: InputDecoration(
                hintText: 'Cari pengumuman...',
                prefixIcon: const Icon(
                  Icons.search,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        tooltip: 'Hapus pencarian',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
            ),
          ),
          Expanded(
            child: filteredPosts.isEmpty
                ? _EmptySearchView(
                    query: _searchQuery,
                    onRefresh: _reload,
                  )
                : _PostList(
                    posts: filteredPosts,
                    onRefresh: _reload,
                    onOpen: _openDetail,
                  ),
          ),
        ],
      );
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
      appBar: AppBar(
        title: const Text('NusaInfo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
            onPressed: _reload,
          ),
        ],
      ),
      floatingActionButton: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: AppMotion.slow,
        curve: Curves.elasticOut,
        builder: (context, value, child) {
          return Transform.scale(scale: value, child: child);
        },
        child: FloatingActionButton(
          onPressed: _openAddPost,
          child: const Icon(Icons.add),
        ),
      ),
      body: FutureBuilder<List<Post>>(
        future: _postsFuture,
        builder: _buildBody,
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.primary),
    );
  }
}

class _EmptySearchView extends StatelessWidget {
  const _EmptySearchView({
    required this.query,
    required this.onRefresh,
  });

  final String query;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.15),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.search_off,
                    size: 44,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Pengumuman tidak ditemukan',
                    textAlign: TextAlign.center,
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tidak ada pengumuman yang cocok dengan "$query".',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PostList extends StatelessWidget {
  const _PostList({
    required this.posts,
    required this.onRefresh,
    required this.onOpen,
  });

  final List<Post> posts;
  final Future<void> Function() onRefresh;
  final ValueChanged<Post> onOpen;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        itemCount: posts.length,
        itemBuilder: (context, index) {
          final post = posts[index];
          return FadeSlideIn(
            key: ValueKey(post.id),
            index: index,
            child: _PostCard(post: post, onTap: () => onOpen(post)),
          );
        },
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({required this.post, required this.onTap});

  final Post post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PressableScale(
        onTap: onTap,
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
              _UserChip(userId: post.userId),
              const SizedBox(height: 10),
              Hero(
                tag: postTitleHeroTag(post.id),
                child: Material(
                  color: Colors.transparent,
                  child: Text(
                    post.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                post.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserChip extends StatelessWidget {
  const _UserChip({required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Pengguna $userId',
        style: const TextStyle(
          fontSize: 11,
          color: AppColors.primary,
        ),
      ),
    );
  }
}