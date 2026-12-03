import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/models.dart';
import '../theme/theme.dart';
import '../widgets/artwork.dart';
import '../widgets/glass.dart';

/// Monthly listening recap — personal, beautiful, stored only on this device.
class RecapScreen extends StatefulWidget {
  const RecapScreen({super.key});

  @override
  State<RecapScreen> createState() => _RecapScreenState();
}

class _RecapScreenState extends State<RecapScreen> {
  int _month = DateTime.now().month;
  int _year = DateTime.now().year;
  late final _recap = Recap(_month, _year);

  void _prev() {
    setState(() {
      if (_month == 1) {
        _month = 12;
        _year--;
      } else {
        _month--;
      }
    });
  }

  void _next() {
    final now = DateTime.now();
    final nextMonth = _month == 12 ? 1 : _month + 1;
    final nextYear = _month == 12 ? _year + 1 : _year;
    if (nextYear > now.year || (nextYear == now.year && nextMonth > now.month)) return;
    setState(() {
      _month = nextMonth;
      _year = nextYear;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppController.I.settings;
    return Theme(
      data: buildTheme(Theme.of(context).brightness),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            _Background(recap: _recap),
            SafeArea(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 100),
                children: [
                  _Header(
                    month: _month,
                    year: _year,
                    onPrev: _prev,
                    onNext: _next,
                    hasPrev: !(_year == settings.firstRunMs ~/ 1000 / 86400 / 30 && _month == DateTime.fromMillisecondsSinceEpoch(settings.firstRunMs).month),
                    hasNext: !(_year == DateTime.now().year && _month == DateTime.now().month),
                  ),
                  _Summary(recap: _recap),
                  _TopArtists(recap: _recap),
                  _TopSongs(recap: _recap),
                  _TopAlbums(recap: _recap),
                  _Genres(recap: _recap),
                  _ListeningTime(recap: _recap),
                  _Discovery(recap: _recap),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Recap {
  Recap(this.month, this.year) {
    final plays = AppController.I.settings.plays;
    final start = DateTime.utc(year, month, 1);
    final end = DateTime.utc(year, month + 1, 1);
    _plays = plays.where((p) {
      final ts = (p['ts'] as num?)?.toInt() ?? 0;
      final dt = DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true);
      return dt.isAfter(start.subtract(const Duration(seconds: 1))) && dt.isBefore(end);
    }).toList();
    _compute();
  }

  final int month, year;
  late final List<Map<String, dynamic>> _plays;
  late int totalMinutes;
  late int totalSongs;
  late int uniqueArtists;
  late int uniqueAlbums;
  late Map<String, int> artistCounts;
  late Map<String, int> songCounts;
  late Map<String, int> albumCounts;
  late Map<String, int> genreCounts;
  late List<({String artist, String song, String album, String? artwork, int count, int minutes})> topArtists;
  late List<({String artist, String song, String album, String? artwork, int count, int minutes})> topSongs;
  late List<({String artist, String album, String? artwork, int count, int minutes})> topAlbums;
  late String topGenre;
  late String firstPlay;
  late String lastPlay;
  late int listeningDays;
  late int newArtists;
  late int newSongs;

  void _compute() {
    if (_plays.isEmpty) {
      totalMinutes = totalSongs = uniqueArtists = uniqueAlbums = listeningDays = newArtists = newSongs = 0;
      artistCounts = songCounts = albumCounts = genreCounts = {};
      topArtists = [];
      topSongs = [];
      topAlbums = [];
      topGenre = firstPlay = lastPlay = '—';
      return;
    }
    _plays.sort((a, b) => ((a['ts'] as num?) ?? 0).compareTo((b['ts'] as num?) ?? 0));

    firstPlay = _fmtDate(_plays.first);
    lastPlay = _fmtDate(_plays.last);

    final days = <int>{};
    for (final p in _plays) {
      final ts = (p['ts'] as num?)?.toInt() ?? 0;
      final dt = DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true);
      days.add(dt.day);
    }
    listeningDays = days.length;

    artistCounts = <String, int>{};
    songCounts = <String, int>{};
    albumCounts = <String, int>{};
    genreCounts = <String, int>{};
    final artistMinutes = <String, int>{};
    final songMinutes = <String, int>{};
    final albumMinutes = <String, int>{};
    final artistArtwork = <String, String?>{};
    final songArtwork = <String, String?>{};
    final albumArtwork = <String, String?>{};
    final artistGenres = <String, Set<String>>{};
    final knownArtistsBefore = <String>{};
    final knownSongsBefore = <String>{};
    final allPlays = AppController.I.settings.plays;
    final monthStartMs = DateTime.utc(year, month, 1).millisecondsSinceEpoch;

    for (final p in allPlays) {
      final ts = (p['ts'] as num?)?.toInt() ?? 0;
      if (ts >= monthStartMs) break;
      if (p['artist'] != null) knownArtistsBefore.add(p['artist'] as String);
      if (p['title'] != null && p['artist'] != null) knownSongsBefore.add('${p['artist']}|${p['title']}'.toLowerCase());
    }

    for (final p in _plays) {
      final artist = (p['artist'] as String?)?.trim() ?? '';
      final title = (p['title'] as String?)?.trim() ?? '';
      final album = (p['album'] as String?)?.trim() ?? '';
      final artwork = p['artwork'] as String?;
      final dur = ((p['durationMs'] as num?)?.toInt() ?? 0);
      final genres = (p['genres'] as List?)?.cast<String>() ?? const [];

      if (artist.isEmpty || title.isEmpty) continue;

      artistCounts[artist] = (artistCounts[artist] ?? 0) + 1;
      songCounts['$artist — $title'] = (songCounts['$artist — $title'] ?? 0) + 1;
      albumCounts['$artist — $album'] = (albumCounts['$artist — $album'] ?? 0) + 1;
      artistMinutes[artist] = (artistMinutes[artist] ?? 0) + dur;
      songMinutes['$artist — $title'] = (songMinutes['$artist — $title'] ?? 0) + dur;
      albumMinutes['$artist — $album'] = (albumMinutes['$artist — $album'] ?? 0) + dur;
      if (artwork != null && artwork.isNotEmpty) {
        artistArtwork[artist] = artwork;
        songArtwork['$artist — $title'] = artwork;
        albumArtwork['$artist — $album'] = artwork;
      }
      for (final g in genres) {
        genreCounts[g] = (genreCounts[g] ?? 0) + 1;
        artistGenres.putIfAbsent(artist, () => {}).add(g);
      }
    }

    totalSongs = _plays.length;
    totalMinutes = (_plays.fold(0, (sum, p) => sum + ((p['durationMs'] as num?)?.toInt() ?? 0)) / 60000).round();
    uniqueArtists = artistCounts.length;
    uniqueAlbums = albumCounts.length;

    topArtists = artistCounts.entries
        .map((e) => (
              artist: e.key,
              song: '',
              album: '',
              artwork: artistArtwork[e.key],
              count: e.value,
              minutes: artistMinutes[e.key] ?? 0,
            ))
        .toList()
          ..sort((a, b) => b.count.compareTo(a.count))
        ..take(5)
        .toList();

    topSongs = songCounts.entries
        .map((e) {
          final parts = e.key.split(' — ');
          return (
            artist: parts.length > 1 ? parts[0] : '',
            song: parts.length > 1 ? parts[1] : e.key,
            album: '',
            artwork: songArtwork[e.key],
            count: e.value,
            minutes: songMinutes[e.key] ?? 0,
          );
        })
        .toList()
          ..sort((a, b) => b.count.compareTo(a.count))
        ..take(10)
        .toList();

    topAlbums = albumCounts.entries
        .map((e) {
          final parts = e.key.split(' — ');
          return (
            artist: parts.length > 1 ? parts[0] : '',
            album: parts.length > 1 ? parts[1] : e.key,
            artwork: albumArtwork[e.key],
            count: e.value,
            minutes: albumMinutes[e.key] ?? 0,
          );
        })
        .toList()
          ..sort((a, b) => b.count.compareTo(a.count))
        ..take(5)
        .toList();

    topGenre = genreCounts.isEmpty ? '—' : genreCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key;

    newArtists = topArtists.where((a) => !knownArtistsBefore.contains(a.artist)).length;
    newSongs = topSongs.where((s) => !knownSongsBefore.contains('${s.artist}|${s.song}'.toLowerCase())).length;
  }

  String _fmtDate(Map<String, dynamic> p) {
    final ts = (p['ts'] as num?)?.toInt() ?? 0;
    final dt = DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true);
    return '${dt.month}/${dt.day}';
  }
}

class _Background extends StatelessWidget {
  const _Background({required this.recap});
  final Recap recap;

  @override
  Widget build(BuildContext context) {
    final hue = context.hue;
    final dark = context.isDark;
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? [
                    const Color(0xFF0A0A0C),
                    hue.withValues(alpha: 0.15),
                    const Color(0xFF0A0A0C),
                  ]
                : [
                    const Color(0xFFF5F5F7),
                    hue.withValues(alpha: 0.08),
                    const Color(0xFFF5F5F7),
                  ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.month,
    required this.year,
    required this.onPrev,
    required this.onNext,
    required this.hasPrev,
    required this.hasNext,
  });
  final int month, year;
  final VoidCallback onPrev, onNext;
  final bool hasPrev, hasNext;

  @override
  Widget build(BuildContext context) {
    final names = const [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: hasPrev ? onPrev : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 28),
                color: hasPrev ? context.accent : context.secondaryText,
              ),
              Text(
                '${names[month - 1]} $year',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              IconButton(
                onPressed: hasNext ? onNext : null,
                icon: const Icon(Icons.chevron_right_rounded, size: 28),
                color: hasNext ? context.accent : context.secondaryText,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Your listening recap',
            style: TextStyle(fontSize: 15, color: context.secondaryText),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.recap});
  final Recap recap;

  @override
  Widget build(BuildContext context) {
    if (recap.totalSongs == 0) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Glass(
          radius: BorderRadius.circular(24),
          blur: 20,
          border: true,
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                Icon(Icons.music_off_rounded, size: 64, color: context.secondaryText),
                const SizedBox(height: 16),
                Text('No listening data for this month', style: TextStyle(fontSize: 18, color: context.secondaryText)),
                const SizedBox(height: 8),
                Text('Play some music to see your recap!', style: TextStyle(fontSize: 14, color: context.tertiaryText)),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _StatCard(
            label: 'Minutes',
            value: recap.totalMinutes.toString(),
            icon: Icons.timer_rounded,
            color: const Color(0xFFE5484D),
          ),
          const SizedBox(width: 12),
          _StatCard(
            label: 'Songs',
            value: recap.totalSongs.toString(),
            icon: Icons.music_note_rounded,
            color: const Color(0xFF8E4EC6),
          ),
          const SizedBox(width: 12),
          _StatCard(
            label: 'Artists',
            value: recap.uniqueArtists.toString(),
            icon: Icons.person_rounded,
            color: const Color(0xFF30A46C),
          ),
          const SizedBox(width: 12),
          _StatCard(
            label: 'Days',
            value: recap.listeningDays.toString(),
            icon: Icons.calendar_today_rounded,
            color: const Color(0xFFF76B15),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label, value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Glass(
      radius: BorderRadius.circular(20),
      blur: 18,
      border: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Column(
          children: [
            Icon(icon, size: 28, color: color),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 12, color: context.secondaryText, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    ),
  );
}

class _TopArtists extends StatelessWidget {
  const _TopArtists({required this.recap});
  final Recap recap;

  @override
  Widget build(BuildContext context) {
    if (recap.topArtists.isEmpty) return const SizedBox.shrink();
    return _Section(
      title: 'Top Artists',
      subtitle: '${recap.newArtists} new this month',
      child: SizedBox(
        height: 160,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: recap.topArtists.length,
          separatorBuilder: (_, __) => const SizedBox(width: 16),
          itemBuilder: (_, i) => _ArtistCard(
            rank: i + 1,
            artist: recap.topArtists[i].artist,
            count: recap.topArtists[i].count,
            minutes: recap.topArtists[i].minutes,
            artwork: recap.topArtists[i].artwork,
          ),
        ),
      ),
    );
  }
}

class _ArtistCard extends StatelessWidget {
  const _ArtistCard({
    required this.rank,
    required this.artist,
    required this.count,
    required this.minutes,
    this.artwork,
  });
  final int rank;
  final String artist;
  final int count;
  final int minutes;
  final String? artwork;

  @override
  Widget build(BuildContext context) => Glass(
    radius: BorderRadius.circular(20),
    blur: 18,
    border: true,
    child: Container(
      width: 150,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Container(
                width: 118,
                height: 118,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: context.chipFill,
                ),
                child: artwork != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Artwork(
                          Track(mediaId: 'recap', title: '', artist: '', artworkUri: artwork),
                          radius: 0,
                          px: 300,
                        ),
                      )
                    : Icon(Icons.person_rounded, size: 48, color: context.secondaryText),
              ),
              Positioned(
                top: 0,
                left: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: context.accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('#$rank', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: context.onAccent)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('$count plays · ${minutes}m', style: TextStyle(fontSize: 12, color: context.secondaryText)),
        ],
      ),
    ),
  );
}

class _TopSongs extends StatelessWidget {
  const _TopSongs({required this.recap});
  final Recap recap;

  @override
  Widget build(BuildContext context) {
    if (recap.topSongs.isEmpty) return const SizedBox.shrink();
    return _Section(
      title: 'Top Songs',
      subtitle: '${recap.newSongs} new discoveries',
      child: Column(
        children: [
          for (var i = 0; i < recap.topSongs.length; i++)
            _SongRow(
              rank: i + 1,
              artist: recap.topSongs[i].artist,
              song: recap.topSongs[i].song,
              count: recap.topSongs[i].count,
              minutes: recap.topSongs[i].minutes,
              artwork: recap.topSongs[i].artwork,
            ),
        ],
      ),
    );
  }
}

class _SongRow extends StatelessWidget {
  const _SongRow({
    required this.rank,
    required this.artist,
    required this.song,
    required this.count,
    required this.minutes,
    this.artwork,
  });
  final int rank;
  final String artist, song;
  final int count, minutes;
  final String? artwork;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
    child: Row(
      children: [
        Container(
          width: 28,
          alignment: Alignment.center,
          child: Text('#$rank', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: rank <= 3 ? context.accent : context.secondaryText)),
        ),
        Artwork(Track(mediaId: 'recap', title: '', artist: '', artworkUri: artwork), size: 56, radius: 8, px: 180),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(song, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: context.secondaryText)),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('$count plays', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            Text('${minutes}m', style: TextStyle(fontSize: 12, color: context.secondaryText)),
          ],
        ),
      ],
    ),
  );
}

class _TopAlbums extends StatelessWidget {
  const _TopAlbums({required this.recap});
  final Recap recap;

  @override
  Widget build(BuildContext context) {
    if (recap.topAlbums.isEmpty) return const SizedBox.shrink();
    return _Section(
      title: 'Top Albums',
      child: SizedBox(
        height: 160,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: recap.topAlbums.length,
          separatorBuilder: (_, __) => const SizedBox(width: 16),
          itemBuilder: (_, i) => _AlbumCard(
            rank: i + 1,
            artist: recap.topAlbums[i].artist,
            album: recap.topAlbums[i].album,
            count: recap.topAlbums[i].count,
            minutes: recap.topAlbums[i].minutes,
            artwork: recap.topAlbums[i].artwork,
          ),
        ),
      ),
    );
  }
}

class _AlbumCard extends StatelessWidget {
  const _AlbumCard({
    required this.rank,
    required this.artist,
    required this.album,
    required this.count,
    required this.minutes,
    this.artwork,
  });
  final int rank;
  final String artist, album;
  final int count, minutes;
  final String? artwork;

  @override
  Widget build(BuildContext context) => Glass(
    radius: BorderRadius.circular(20),
    blur: 18,
    border: true,
    child: Container(
      width: 150,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Container(
                width: 118,
                height: 118,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: context.chipFill,
                ),
                child: artwork != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Artwork(
                          Track(mediaId: 'recap', title: '', artist: '', artworkUri: artwork),
                          radius: 0,
                          px: 300,
                        ),
                      )
                    : Icon(Icons.album_rounded, size: 48, color: context.secondaryText),
              ),
              Positioned(
                top: 0,
                left: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: context.accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('#$rank', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: context.onAccent)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(album, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: context.secondaryText)),
          const SizedBox(height: 4),
          Text('$count plays · ${minutes}m', style: TextStyle(fontSize: 11, color: context.tertiaryText)),
        ],
      ),
    ),
  );
}

class _Genres extends StatelessWidget {
  const _Genres({required this.recap});
  final Recap recap;

  @override
  Widget build(BuildContext context) {
    final genreCounts = <String, int>{};
    for (final p in AppController.I.settings.plays) {
      final ts = (p['ts'] as num?)?.toInt() ?? 0;
      final dt = DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true);
      if (dt.year == recap.year && dt.month == recap.month) {
        final genres = (p['genres'] as List?)?.cast<String>() ?? const [];
        for (final g in genres) genreCounts[g] = (genreCounts[g] ?? 0) + 1;
      }
    }
    if (genreCounts.isEmpty) return const SizedBox.shrink();
    final top = genreCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return _Section(
      title: 'Top Genre',
      subtitle: recap.topGenre,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: top.take(8).map((e) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: context.chipFill,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: context.separator, width: 0.6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(e.key, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              Text('${e.value}', style: TextStyle(fontSize: 13, color: context.secondaryText, fontWeight: FontWeight.w600)),
            ],
          ),
        )).toList(),
        ),
      ),
    );
  }
}

class _ListeningTime extends StatelessWidget {
  const _ListeningTime({required this.recap});
  final Recap recap;

  @override
  Widget build(BuildContext context) {
    final plays = AppController.I.settings.plays;
    final byHour = List<int>.filled(24, 0);
    final byDay = List<int>.filled(7, 0);
    for (final p in plays) {
      final ts = (p['ts'] as num?)?.toInt() ?? 0;
      final dt = DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true);
      if (dt.year == recap.year && dt.month == recap.month) {
        byHour[dt.hour]++;
        byDay[dt.weekday % 7]++;
      }
    }
    final peakHour = byHour.indexWhere((v) => v == byHour.reduce((a, b) => a > b ? a : b));
    final peakDay = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][byDay.indexWhere((v) => v == byDay.reduce((a, b) => a > b ? a : b))];

    return _Section(
      title: 'When You Listen',
      subtitle: 'Peak: $peakDay at ${peakHour.toString().padLeft(2, '0')}:00',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Glass(
          radius: BorderRadius.circular(20),
          blur: 18,
          border: true,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                SizedBox(
                  height: 120,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var h = 0; h < 24; h++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                AnimatedContainer(
                                  duration: Duration(milliseconds: 300 + h * 30),
                                  curve: Curves.easeOutCubic,
                                  width: double.infinity,
                                  height: byHour[h] == 0 ? 4 : (byHour[h] / byHour.reduce((a, b) => a > b ? a : b) * 100).clamp(4.0, 100.0),
                                  decoration: BoxDecoration(
                                    color: h == peakHour ? context.accent : context.hue.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text('${h.toString().padLeft(2, '0')}:00', style: TextStyle(fontSize: 9, color: context.tertiaryText)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Discovery extends StatelessWidget {
  const _Discovery({required this.recap});
  final Recap recap;

  @override
  Widget build(BuildContext context) {
    final firstRun = AppController.I.settings.firstRunMs;
    final firstRunDate = DateTime.fromMillisecondsSinceEpoch(firstRun);
    final isFirstMonth = firstRunDate.year == recap.year && firstRunDate.month == recap.month;

    return _Section(
      title: 'Discovery',
      subtitle: isFirstMonth ? 'Your first month with Aurora' : 'New artists and songs this month',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Expanded(child: _DiscoveryCard(
              icon: Icons.person_add_rounded,
              label: 'New Artists',
              value: recap.newArtists.toString(),
              color: const Color(0xFFE5484D),
            )),
            const SizedBox(width: 12),
            Expanded(child: _DiscoveryCard(
              icon: Icons.library_add_rounded,
              label: 'New Songs',
              value: recap.newSongs.toString(),
              color: const Color(0xFF30A46C),
            )),
            const SizedBox(width: 12),
            Expanded(child: _DiscoveryCard(
              icon: Icons.timer_rounded,
              label: 'Avg/Day',
              value: recap.listeningDays > 0 ? '${(recap.totalMinutes / recap.listeningDays).round()}m' : '0m',
              color: const Color(0xFF8E4EC6),
            )),
          ],
        ),
      ),
    );
  }
}

class _DiscoveryCard extends StatelessWidget {
  const _DiscoveryCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Glass(
    radius: BorderRadius.circular(20),
    blur: 18,
    border: true,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Icon(icon, size: 28, color: color),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 12, color: context.secondaryText, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.child,
    this.subtitle,
  });
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (subtitle != null) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              Text(subtitle!, style: TextStyle(fontSize: 14, color: context.secondaryText, fontWeight: FontWeight.w600)),
            ],
          ),
        ] else
          Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        child,
      ],
    ),
  );
}