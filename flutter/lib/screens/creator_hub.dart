import 'package:flutter/material.dart';
import '../design/creatoros_design_system.dart';
import 'design_studio.dart';
import 'three_d_studio.dart';
import 'video_studio_v32.dart';
import 'audio_studio_v57.dart';
import '../services/device_file_service.dart';

class CreatorHub extends StatefulWidget {
  const CreatorHub({super.key});
  @override
  State<CreatorHub> createState() => _CreatorHubState();
}

class _CreatorHubState extends State<CreatorHub> {
  int nav = 0;
  final List<CreatorOSDeviceFile> deviceFiles = [];

  final recent = const [
    ('YouTube Video Edit', 'Video', 'Today · 03:24', Icons.movie_creation_outlined),
    ('Podcast Audio', 'Audio', 'Yesterday · 07:18', Icons.graphic_eq),
    ('Forex Thumbnail', 'Design', '2 days ago', Icons.image_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final mobile = c.maxWidth < 760;
        final compactDesktop = c.maxWidth < 1120;
        return Scaffold(
          backgroundColor: CreatorOSDesign.bg,
          body: SafeArea(
            child: mobile
                ? _mobileBody()
                : Row(children: [
                    _desktopSidebar(compact: compactDesktop),
                    Expanded(child: _content()),
                  ]),
          ),
          bottomNavigationBar: mobile ? _mobileNav() : null,
          floatingActionButton: mobile && nav == 0
              ? _createFab()
              : null,
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerDocked,
        );
      },
    );
  }

  Widget _mobileBody() {
    return _content(mobile: true);
  }

  Widget _mobileNav() {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: const Color(0xff0c0d14),
        border: Border(top: BorderSide(color: CreatorOSDesign.border)),
      ),
      child: Row(
        children: [
          Expanded(child: _bottomItem(Icons.home_rounded, 'Home', 0)),
          Expanded(child: _bottomItem(Icons.folder_outlined, 'Projects', 6)),
          const SizedBox(width: 72),
          Expanded(child: _bottomItem(Icons.auto_awesome, 'AI Tools', 5)),
          Expanded(child: _bottomItem(Icons.person_outline_rounded, 'Profile', 12)),
        ],
      ),
    );
  }

  Widget _bottomItem(IconData icon, String label, int index) {
    final active = nav == index;
    return InkWell(
      onTap: () => _setNav(index),
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 76,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 23,
                color: active ? CreatorOSDesign.violet : CreatorOSDesign.muted),
            const SizedBox(height: 4),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                  color: active ? CreatorOSDesign.violet : CreatorOSDesign.muted,
                )),
          ],
        ),
      ),
    );
  }

  Widget _createFab() {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: CreatorOSDesign.surface3,
        border: Border.all(color: CreatorOSDesign.border),
        boxShadow: [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          )
        ],
      ),
      child: FloatingActionButton(
        elevation: 0,
        backgroundColor: CreatorOSDesign.violet,
        onPressed: () => _openCreate(),
        child: const Icon(Icons.add, size: 34),
      ),
    );
  }

  Widget _desktopSidebar({required bool compact}) {
    return Container(
      width: compact ? 76 : 248,
      color: CreatorOSDesign.surface,
      child: Column(
        children: [
          _brand(compact: compact),
          _navTile(Icons.home_rounded, 'Home', 0, compact: compact),
          _navTile(Icons.video_library_outlined, 'Video Studio', 1, compact: compact),
          _navTile(Icons.graphic_eq, 'Audio Studio', 2, compact: compact),
          _navTile(Icons.design_services_outlined, 'Design Studio', 3, compact: compact),
          _navTile(Icons.view_in_ar_outlined, '3D Studio', 4, compact: compact),
          _navTile(Icons.auto_awesome_outlined, 'AI Tools', 5, compact: compact),
          const SizedBox(height: 10),
          const Divider(),
          _navTile(Icons.folder_outlined, 'Projects', 6, compact: compact),
          _navTile(Icons.grid_view_outlined, 'Templates', 7, compact: compact),
          _navTile(Icons.photo_library_outlined, 'Assets', 8, compact: compact),
          _navTile(Icons.folder_copy_outlined, 'Device Files', 9, compact: compact),
          const Spacer(),
          _navTile(Icons.person_outline_rounded, 'Profile', 12, compact: compact),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _brand({required bool compact}) {
    final mark = Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        color: CreatorOSDesign.violet,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(child: Text('C',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900))),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(compact ? 14 : 20, 20, compact ? 14 : 20, 24),
      child: compact ? mark : Row(children: [
        mark,
        const SizedBox(width: 10),
        const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('CreatorOS', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          Text('Create. Enhance. Share.',
            style: TextStyle(fontSize: 10, color: CreatorOSDesign.muted)),
        ]),
      ]),
    );
  }

  Widget _navTile(IconData icon, String label, int index, {required bool compact}) {
    final active = nav == index;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 9 : 10, vertical: 2),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        selected: active,
        selectedTileColor: CreatorOSDesign.violet.withOpacity(.14),
        leading: Icon(icon,
            color: active ? CreatorOSDesign.violet : CreatorOSDesign.muted),
        title: compact ? null : Text(label,
            style: TextStyle(
              fontWeight: active ? FontWeight.w800 : FontWeight.w500,
              color: Colors.white,
            )),
        onTap: () => _setNav(index),
      ),
    );
  }

  void _showToolSearch() {
    final items = <({String name, String group, String description, int nav, IconData icon})>[
      (name: 'Video Studio', group: 'Video', description: 'Timeline, effects, transitions, enhancement and export', nav: 1, icon: Icons.movie_creation_outlined),
      (name: 'Audio Studio', group: 'Audio', description: 'Record, clean, enhance, mix and export audio', nav: 2, icon: Icons.graphic_eq),
      (name: 'Design Studio', group: 'Design', description: 'Graphics, thumbnails, posters and visual editing', nav: 3, icon: Icons.design_services_outlined),
      (name: '3D Studio', group: '3D', description: '3D creative workspace', nav: 4, icon: Icons.view_in_ar_outlined),
      (name: 'AI Tools', group: 'AI', description: 'AI-powered creator tools and enhancement', nav: 5, icon: Icons.auto_awesome_outlined),
      (name: 'Projects', group: 'Workspace', description: 'Projects, versions and creative work', nav: 6, icon: Icons.folder_outlined),
      (name: 'Templates', group: 'Workspace', description: 'Reusable creative templates', nav: 7, icon: Icons.grid_view_outlined),
      (name: 'Assets', group: 'Workspace', description: 'Reusable media assets', nav: 8, icon: Icons.photo_library_outlined),
      (name: 'Device Files', group: 'Import', description: 'Import photos, video and audio from your device', nav: 9, icon: Icons.folder_copy_outlined),
    ];
    showSearch(
      context: context,
      delegate: _CreatorToolSearchDelegate(
        items: items,
        onSelected: (item) {
          Navigator.pop(context);
          _setNav(item.nav);
        },
      ),
    );
  }

  void _setNav(int index) {
    if (index == 12) {
      setState(() => nav = 12);
      return;
    }
    if (index == 1) {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => const VideoStudioV32()));
      return;
    }
    if (index == 2) {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => const AudioStudioV57()));
      return;
    }
    if (index == 3) {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => const DesignStudio()));
      return;
    }
    if (index == 4) {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => const ThreeDStudio()));
      return;
    }
    setState(() => nav = index);
  }

  Widget _content({bool mobile = false}) {
    if (nav == 5) return _aiPage(mobile);
    if (nav == 6) return _projectsPage(mobile);
    if (nav == 7) return _templatesPage(mobile);
    if (nav == 8) return _assetsPage(mobile);
    if (nav == 9) return _deviceFilesPage(mobile);
    if (nav == 12) return _profilePage(mobile);
    return _homePage(mobile);
  }

  Widget _homePage(bool mobile) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(mobile ? 18 : 36, 22, mobile ? 18 : 36,
          mobile ? 96 : 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _homeHeader(mobile),
          const SizedBox(height: 26),
          _hero(mobile),
          const SizedBox(height: 26),
          _creationChoices(mobile),
          const SizedBox(height: 30),
          _recentHeader(),
          const SizedBox(height: 10),
          ...recent.map(_recentItem),
        ],
      ),
    );
  }

  Widget _homeHeader(bool mobile) {
    return Row(
      children: [
        if (mobile)
          _brand(compact: false)
        else
          const Spacer(),
        const Spacer(),
        IconButton(
          onPressed: _showToolSearch,
          tooltip: 'Search CreatorOS',
          icon: const Icon(Icons.search_rounded),
        ),
        const SizedBox(width: 4),
        const CircleAvatar(
          radius: 18,
          backgroundColor: CreatorOSDesign.violet,
          child: Text('S',
              style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
        ),
      ],
    );
  }

Widget _hero(bool mobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(mobile ? 20 : 28),
      decoration: BoxDecoration(
        color: CreatorOSDesign.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: CreatorOSDesign.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: CreatorOSDesign.violet.withOpacity(.10),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text('CREATOR WORKSPACE',
            style: TextStyle(fontSize: 10, letterSpacing: 1.2,
              fontWeight: FontWeight.w900, color: CreatorOSDesign.violetBright)),
        ),
        const SizedBox(height: 13),
        Text('Welcome back, Saddam.',
          style: TextStyle(fontSize: mobile ? 27 : 34, height: 1.08,
            fontWeight: FontWeight.w900, letterSpacing: -.7)),
        const SizedBox(height: 8),
        const Text('Create something people will love.',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('Choose an outcome, start from a ready-made direction, or open a professional studio. CreatorOS is designed for creators everywhere.',
          style: TextStyle(color: CreatorOSDesign.muted, fontSize: 13, height: 1.45)),
        const SizedBox(height: 18),
        Wrap(spacing: 10, runSpacing: 10, children: [
          FilledButton.icon(onPressed: _openCreate, icon: const Icon(Icons.add, size: 19), label: const Text('New project')),
          OutlinedButton.icon(onPressed: () => setState(() => nav = 6),
            icon: const Icon(Icons.folder_open_outlined, size: 18), label: const Text('Open projects')),
        ]),
      ]),
    );
  }

  Widget _creationChoices(bool mobile) {
    final choices = [
      ('Video', 'Videos people can watch', 'Reels • TikTok • YouTube • ads', Icons.movie_creation_outlined, 1),
      ('Audio', 'Voice & music that sound clear', 'Podcasts • voiceovers • music • SFX', Icons.graphic_eq, 2),
      ('Design', 'Visuals ready to publish', 'Thumbnails • posts • posters • brands', Icons.design_services_outlined, 3),
      ('3D', 'Objects & scenes in 3D', 'Creative scenes • product concepts • objects', Icons.view_in_ar_outlined, 4),
      ('AI', 'Enhance your content with AI', 'Video quality • audio cleanup • guided tools', Icons.auto_awesome_outlined, 5),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Start with what you want to make',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                  SizedBox(height: 5),
                  Text('No editing knowledge required. Pick an outcome and CreatorOS takes you to the right workspace.',
                      style: TextStyle(color: CreatorOSDesign.muted, fontSize: 12.5, height: 1.35)),
                ],
              ),
            ),
            if (!mobile)
              TextButton.icon(
                onPressed: _openCreate,
                icon: const Icon(Icons.auto_awesome_outlined, size: 17),
                label: const Text('See all options'),
              ),
          ],
        ),
        const SizedBox(height: 14),
        GridView.builder(
          itemCount: choices.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: mobile ? 2 : 5,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: mobile ? .86 : .74,
          ),
          itemBuilder: (_, i) {
            final x = choices[i];
            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _openGuidedCreate(x.$1),
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: CreatorOSDesign.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: CreatorOSDesign.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: CreatorOSDesign.violet.withOpacity(.14),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(x.$4, color: CreatorOSDesign.violet, size: 23),
                          ),
                          const Spacer(),
                          const Icon(Icons.arrow_outward_rounded,
                              size: 17, color: CreatorOSDesign.muted),
                        ],
                      ),
                      const Spacer(),
                      Text(x.$1,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 5),
                      Text(x.$2,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.w700,
                              height: 1.25)),
                      const SizedBox(height: 6),
                      Text(x.$3,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: CreatorOSDesign.muted,
                              fontSize: 10,
                              height: 1.3)),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _studioGrid(bool mobile) {
    final cards = [
      ('Video Studio', 'Edit, enhance, add effects\nand more', Icons.movie_creation_outlined, 1),
      ('Audio Studio', 'Record, clean, enhance\nand mix audio', Icons.graphic_eq, 2),
      ('Design Studio', 'Create graphics, thumbnails,\nposters and more', Icons.image_outlined, 3),
      ('AI Tools', 'Powered by AI to enhance\nyour content', Icons.auto_awesome, 5),
    ];

    return GridView.count(
      crossAxisCount: mobile ? 2 : 4,
      crossAxisSpacing: mobile ? 12 : 18,
      mainAxisSpacing: mobile ? 12 : 18,
      childAspectRatio: mobile ? .98 : 1.15,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: cards.map((x) => _studioCard(x, mobile)).toList(),
    );
  }

  Widget _studioCard(
      (String, String, IconData, int) x, bool mobile) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => _setNav(x.$4),
      child: Container(
        padding: EdgeInsets.all(mobile ? 15 : 20),
        decoration: BoxDecoration(
          color: CreatorOSDesign.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: CreatorOSDesign.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(x.$3, size: mobile ? 36 : 42, color: Colors.white),
            const Spacer(),
            Text(x.$1,
                style: TextStyle(
                    fontSize: mobile ? 19 : 21, fontWeight: FontWeight.w900)),
            const SizedBox(height: 7),
            Text(x.$2,
                style: TextStyle(
                    color: Colors.white.withOpacity(.78),
                    height: 1.25,
                    fontSize: mobile ? 11 : 12)),
            const Spacer(),
            Align(
              alignment: Alignment.bottomRight,
              child: Icon(Icons.arrow_forward_rounded,
                  color: Colors.white.withOpacity(.9), size: 25),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recentHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text('Recent Projects',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        ),
        TextButton(
          onPressed: () => setState(() => nav = 6),
          child: const Text('See All →'),
        ),
      ],
    );
  }

  Widget _recentItem(
      (String, String, String, IconData) x) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: CreatorOSDesign.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: CreatorOSDesign.border),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 52,
            decoration: BoxDecoration(
              color: CreatorOSDesign.surface3,
              border: Border.all(color: CreatorOSDesign.border),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(x.$4, color: CreatorOSDesign.violet, size: 27),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(x.$1,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(x.$3,
                    style: const TextStyle(
                        fontSize: 11, color: CreatorOSDesign.muted)),
              ],
            ),
          ),
          const Icon(Icons.more_vert, color: CreatorOSDesign.muted),
        ],
      ),
    );
  }

  Widget _aiPage(bool mobile) {
    final actions = [
      ('Improve video quality', 'Open the real Video Studio quality workflow.', Icons.hd, true, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const VideoStudioV32(creationPreset: 'Improve video quality')));
      }),
      ('Clean audio', 'Open the real Audio Studio cleanup workflow.', Icons.graphic_eq, true, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const AudioStudioV57(creationPreset: 'Clean a recording')));
      }),
      ('Generate / assistant AI', 'Requires an AI backend connection that is not connected in V66.', Icons.auto_awesome_outlined, false, null),
      ('Background removal', 'Requires an AI inference service; not connected in V66.', Icons.person_remove_outlined, false, null),
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(mobile ? 18 : 36, 28, mobile ? 18 : 36, 96),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(color: CreatorOSDesign.violet.withOpacity(.16), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.auto_awesome, color: CreatorOSDesign.violet)),
          const SizedBox(width: 13),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('AI Tools', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            Text('Only real CreatorOS workflows are presented as ready; generative AI remains unconnected.', style: TextStyle(color: CreatorOSDesign.muted, fontSize: 13)),
          ])),
        ]),
        const SizedBox(height: 18),
        Container(width: double.infinity, padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: CreatorOSDesign.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: CreatorOSDesign.border)), child: const Row(children: [
          Icon(Icons.verified_outlined, color: Colors.greenAccent, size: 20), SizedBox(width: 10),
          Expanded(child: Text('Available now: video quality and audio cleanup workflows. Generative AI actions remain explicitly marked as not connected.', style: TextStyle(fontSize: 12.5, height: 1.35))),
        ])),
        const SizedBox(height: 18),
        GridView.builder(
          itemCount: actions.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: mobile ? 1 : 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: mobile ? 2.4 : 2.1),
          itemBuilder: (_, i) {
            final a=actions[i];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: CreatorOSDesign.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: CreatorOSDesign.border)),
              child: Row(children: [
                Container(width: 44, height: 44, decoration: BoxDecoration(color: a.$4 ? CreatorOSDesign.violet.withOpacity(.14) : Colors.orange.withOpacity(.12), borderRadius: BorderRadius.circular(13)), child: Icon(a.$3, color: a.$4 ? CreatorOSDesign.violet : Colors.orange)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(a.$1, style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(a.$2, style: const TextStyle(fontSize: 11, color: CreatorOSDesign.muted, height: 1.3)),
                  const SizedBox(height: 8),
                  if(a.$4) OutlinedButton(onPressed: a.$5, child: const Text('Open workflow')) else const Text('Not connected', style: TextStyle(fontSize: 11, color: Colors.orange)),
                ])),
              ]),
            );
          },
        ),
      ]),
    );
  }

  Widget _projectsPage(bool mobile) => _simplePage(
        'Projects',
        'Create and manage your work.',
        Icons.folder_outlined,
        [
          ('All Projects', 'Video, audio, design and AI projects.', Icons.dashboard_outlined),
          ('Recent', 'Continue your latest work.', Icons.history),
          ('Favorites', 'Your most-used projects.', Icons.star_border),
          ('Shared', 'Projects shared with collaborators.', Icons.share_outlined),
        ],
        mobile,
      );

  Widget _templatesPage(bool mobile) => _simplePage(
        'Templates',
        'Start faster with ready-to-edit formats.',
        Icons.grid_view_outlined,
        [
          ('TikTok / Reels', 'Vertical creator templates.', Icons.video_collection),
          ('YouTube', 'Thumbnails, intros and end screens.', Icons.play_circle_outline),
          ('Instagram', 'Posts, stories and carousels.', Icons.camera_alt_outlined),
          ('Business', 'Ads, flyers and promos.', Icons.business_center_outlined),
        ],
        mobile,
      );

  Widget _deviceFilesPage(bool mobile) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(mobile ? 18 : 36, 28, mobile ? 18 : 36, 96),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(color: CreatorOSDesign.violet.withOpacity(.16), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.folder_copy_outlined, color: CreatorOSDesign.violet)),
          const SizedBox(width: 13),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Device Files', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            Text('Import, organize, edit, export and share your device media.', style: TextStyle(color: CreatorOSDesign.muted, fontSize: 13)),
          ])),
          FilledButton.icon(onPressed: _importDeviceFiles, icon: const Icon(Icons.file_upload_outlined), label: const Text('Import')),
        ]),
        const SizedBox(height: 22),
        if (deviceFiles.isEmpty) Container(width: double.infinity, padding: const EdgeInsets.all(28), decoration: BoxDecoration(color: CreatorOSDesign.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: CreatorOSDesign.border)), child: const Column(children: [Icon(Icons.folder_open_outlined, size: 46, color: CreatorOSDesign.muted), SizedBox(height: 12), Text('No imported files yet', style: TextStyle(fontWeight: FontWeight.w800)), SizedBox(height: 5), Text('Bring photos, video, audio or CreatorOS projects from your device.', textAlign: TextAlign.center, style: TextStyle(color: CreatorOSDesign.muted, fontSize: 12))]))
        else ...deviceFiles.map(_deviceFileCard),
      ]),
    );
  }

  Widget _deviceFileCard(CreatorOSDeviceFile file) {
    final icon = switch (file.type) {
      CreatorOSFileType.image => Icons.image_outlined,
      CreatorOSFileType.video => Icons.movie_outlined,
      CreatorOSFileType.audio => Icons.graphic_eq,
      CreatorOSFileType.project => Icons.description_outlined,
      CreatorOSFileType.other => Icons.insert_drive_file_outlined,
    };
    return Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: CreatorOSDesign.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: CreatorOSDesign.border)), child: Row(children: [
      Container(width: 48, height: 48, decoration: BoxDecoration(color: CreatorOSDesign.surface3, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: CreatorOSDesign.violet)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(file.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 3), Text('\${_formatBytes(file.sizeBytes)} • \${file.type.name}', style: const TextStyle(fontSize: 11, color: CreatorOSDesign.muted))])),
      PopupMenuButton<String>(tooltip: 'File actions', onSelected: (action) => _deviceFileAction(action, file), itemBuilder: (_) => const [
        PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Open in studio'))),
        PopupMenuItem(value: 'download', child: ListTile(leading: Icon(Icons.download_outlined), title: Text('Save to device'))),
        PopupMenuItem(value: 'share', child: ListTile(leading: Icon(Icons.share_outlined), title: Text('Share to apps'))),
        PopupMenuItem(value: 'link', child: ListTile(leading: Icon(Icons.link_outlined), title: Text('Share link'))),
        PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Delete from CreatorOS'))),
      ]),
    ]));
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '\${bytes} B';
    if (bytes < 1024 * 1024) return '\${(bytes / 1024).toStringAsFixed(1)} KB';
    return '\${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _importDeviceFiles() async {
    try {
      final picked = await DeviceFileService.pickFiles();
      if (!mounted || picked.isEmpty) return;
      setState(() => deviceFiles.addAll(picked));
      _snack('\${picked.length} file(s) imported into CreatorOS.');
    } catch (e) { if (mounted) _snack('Import failed: $e'); }
  }

  Future<void> _deviceFileAction(String action, CreatorOSDeviceFile file) async {
    if (action == 'delete') {
      final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Delete from CreatorOS?'), content: Text('This removes “\${file.name}” from the current CreatorOS library. The original file on your device is not deleted.'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete'))]));
      if (confirm == true && mounted) { setState(() => deviceFiles.removeWhere((f) => f.id == file.id)); _snack('Removed from CreatorOS.'); }
      return;
    }
    if (action == 'download') { final path = await DeviceFileService.saveDeviceFile(file); if (mounted) _snack(path == null ? 'Save cancelled.' : 'Saved to device.'); return; }
    if (action == 'share') { await DeviceFileService.shareFile(file, title: 'Share \${file.name}'); return; }
    if (action == 'link') { try { if (mounted) _snack('Publishing ${file.name}…'); final result = await DeviceFileService.publishAndCreateShareLink(file); final link = result['shareUrl']?.toString(); if (link != null && link.isNotEmpty && mounted) { await showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text('Share link ready'), content: SelectableText(link), actions: [TextButton(onPressed: () async { await DeviceFileService.copyShareLink(link); if (ctx.mounted) Navigator.pop(ctx); }, child: const Text('Copy link')), FilledButton(onPressed: () { Navigator.pop(ctx); DeviceFileService.shareLink(link, title: 'Share ${file.name}'); }, child: const Text('Share'))])); } } catch (e) { if (mounted) _snack('Share link failed: $e'); } return; }
    if (action == 'edit') {
      switch (file.type) {
        case CreatorOSFileType.video: if (mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => const VideoStudioV32())); break;
        case CreatorOSFileType.audio: if (mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => const AudioStudioV57())); break;
        case CreatorOSFileType.image: if (mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => const DesignStudio())); break;
        default: _snack('This file type does not have a CreatorOS editor yet.');
      }
    }
  }

  void _snack(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  Widget _assetsPage(bool mobile) => _simplePage(
        'Assets',
        'Keep your media organized.',
        Icons.photo_library_outlined,
        [
          ('My uploads', 'Images, videos and audio.', Icons.upload_file),
          ('Stock media', 'Reusable visual assets.', Icons.collections),
          ('Music & SFX', 'Music beds and sound effects.', Icons.music_note),
          ('Brand Kit', 'Logos, colors and brand rules.', Icons.branding_watermark),
        ],
        mobile,
      );

  Widget _profilePage(bool mobile) => _simplePage(
        'Profile',
        'Manage your CreatorOS account.',
        Icons.person_outline_rounded,
        [
          ('Account', 'Your profile and account details.', Icons.person_outline),
          ('Plan', 'Manage your Free or Pro plan.', Icons.workspace_premium_outlined),
          ('Settings', 'Preferences and app settings.', Icons.settings_outlined),
          ('Security', 'Password and account security.', Icons.lock_outline),
        ],
        mobile,
      );

  Widget _simplePage(String title, String subtitle, IconData icon,
      List<(String, String, IconData)> cards, bool mobile) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(mobile ? 18 : 36, 28, mobile ? 18 : 36, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: CreatorOSDesign.violet.withOpacity(.16),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: CreatorOSDesign.violet),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 26, fontWeight: FontWeight.w900)),
                    Text(subtitle,
                        style: const TextStyle(
                            color: CreatorOSDesign.muted, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          GridView.count(
            crossAxisCount: mobile ? 2 : 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: mobile ? 1.05 : 1.45,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: cards
                .map((c) => Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: CreatorOSDesign.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: CreatorOSDesign.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(c.$3, color: CreatorOSDesign.violet, size: 28),
                          const Spacer(),
                          Text(c.$1,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 5),
                          Text(c.$2,
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: CreatorOSDesign.muted,
                                  height: 1.3)),
                        ],
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }

  void _openCreate() {
    _openGuidedCreate('Choose');
  }

  void _openPresetStudio(int navIndex, String preset) {
    if (navIndex == 1) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => VideoStudioV32(creationPreset: preset)));
      return;
    }
    if (navIndex == 2) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => AudioStudioV57(creationPreset: preset)));
      return;
    }
    if (navIndex == 3) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => DesignStudio(creationPreset: preset)));
      return;
    }
    if (navIndex == 4) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => ThreeDStudio(creationPreset: preset)));
      return;
    }
    if (navIndex == 5 && preset == 'Other AI tools') {
      setState(() => nav = 5);
      return;
    }
    _openGuidedAi(preset);
  }

  void _openGuidedAi(String goal) {
    if (goal == 'Improve video quality') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const VideoStudioV32(creationPreset: 'Improve video quality')));
      return;
    }
    if (goal == 'Clean audio') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AudioStudioV57(creationPreset: 'Clean a recording')));
      return;
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('AI connection status'),
        content: const Text('This AI action needs a connected AI backend. CreatorOS has not connected one yet, so this action is intentionally not presented as completed.'),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ),
    );
  }

  void _openGuidedCreate(String kind) {
    final normalized = kind.toLowerCase();
    final List<({String title, String subtitle, IconData icon, int nav})> options;

    if (normalized == 'video') {
      options = [
        (title: 'Short / Reel / TikTok', subtitle: 'Vertical video for social media', icon: Icons.smartphone, nav: 1),
        (title: 'YouTube video', subtitle: 'Long-form or channel content', icon: Icons.play_circle_outline, nav: 1),
        (title: 'Ad / Promo', subtitle: 'Product, service or business promotion', icon: Icons.campaign_outlined, nav: 1),
        (title: 'Tutorial / How-to', subtitle: 'Teach something step by step', icon: Icons.school_outlined, nav: 1),
        (title: 'Vlog / Story', subtitle: 'Personal or documentary-style content', icon: Icons.video_camera_back_outlined, nav: 1),
        (title: 'Music video', subtitle: 'Edit visuals around a song', icon: Icons.music_video, nav: 1),
        (title: 'Start from scratch', subtitle: 'Open the full professional editor', icon: Icons.edit_note_outlined, nav: 1),
      ];
    } else if (normalized == 'audio') {
      options = [
        (title: 'Record voice', subtitle: 'Voice-over, narration or spoken content', icon: Icons.mic_none_outlined, nav: 2),
        (title: 'Clean a recording', subtitle: 'Reduce noise and improve clarity', icon: Icons.graphic_eq, nav: 2),
        (title: 'Podcast', subtitle: 'Edit spoken audio and episodes', icon: Icons.podcasts, nav: 2),
        (title: 'Music / Mix', subtitle: 'Arrange tracks and shape the sound', icon: Icons.music_note_outlined, nav: 2),
        (title: 'Sound effects', subtitle: 'Prepare and edit effects', icon: Icons.surround_sound_outlined, nav: 2),
        (title: 'Start from scratch', subtitle: 'Open the full audio workspace', icon: Icons.edit_note_outlined, nav: 2),
      ];
    } else if (normalized == 'design') {
      options = [
        (title: 'YouTube thumbnail', subtitle: 'Make a strong thumbnail quickly', icon: Icons.video_library_outlined, nav: 3),
        (title: 'Social media post', subtitle: 'Instagram, Facebook, X and more', icon: Icons.share_outlined, nav: 3),
        (title: 'Poster / Flyer', subtitle: 'Events, announcements and promotions', icon: Icons.article_outlined, nav: 3),
        (title: 'Logo / Brand visual', subtitle: 'Build a simple visual identity', icon: Icons.branding_watermark, nav: 3),
        (title: 'Advertisement', subtitle: 'Create a graphic for a product or service', icon: Icons.campaign_outlined, nav: 3),
        (title: 'Start from scratch', subtitle: 'Open the full design workspace', icon: Icons.edit_note_outlined, nav: 3),
      ];
    } else if (normalized == '3d') {
      options = [
        (title: '3D object', subtitle: 'Start with a ready 3D object', icon: Icons.category_outlined, nav: 4),
        (title: '3D scene', subtitle: 'Start with a cube and sphere scene', icon: Icons.landscape_outlined, nav: 4),
        (title: 'Start from scratch', subtitle: 'Open the full 3D workspace with an empty scene', icon: Icons.edit_note_outlined, nav: 4),
      ];
    } else if (normalized == 'ai') {
      options = [
        (title: 'Improve video quality', subtitle: 'Open the real video enhancement workspace', icon: Icons.hd, nav: 5),
        (title: 'Clean audio', subtitle: 'Open the real audio cleanup workspace', icon: Icons.graphic_eq, nav: 5),
        (title: 'Other AI tools', subtitle: 'See AI tools and connection status', icon: Icons.auto_awesome_outlined, nav: 5),
      ];
    } else {
      options = [
        (title: 'Video', subtitle: 'Create and edit videos', icon: Icons.movie_creation_outlined, nav: 1),
        (title: 'Audio', subtitle: 'Create and improve audio', icon: Icons.graphic_eq, nav: 2),
        (title: 'Design', subtitle: 'Make graphics and visuals', icon: Icons.design_services_outlined, nav: 3),
        (title: '3D', subtitle: 'Build objects and scenes', icon: Icons.view_in_ar_outlined, nav: 4),
        (title: 'AI', subtitle: 'Enhance and automate creative work', icon: Icons.auto_awesome_outlined, nav: 5),
      ];
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: CreatorOSDesign.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760, maxHeight: 680),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  normalized == 'choose'
                      ? 'What do you want to create?'
                      : 'What are you making?',
                  style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Choose the goal that is closest to what you want. You can still use every advanced tool later.',
                  style: TextStyle(color: CreatorOSDesign.muted, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: options.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final option = options[i];
                      return Material(
                        color: CreatorOSDesign.surface2,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _openPresetStudio(option.nav, option.title);
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: CreatorOSDesign.violet.withOpacity(.12),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Icon(option.icon, color: CreatorOSDesign.violet),
                                ),
                                const SizedBox(width: 13),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(option.title,
                                          style: const TextStyle(fontWeight: FontWeight.w800)),
                                      const SizedBox(height: 3),
                                      Text(option.subtitle,
                                          style: const TextStyle(
                                              color: CreatorOSDesign.muted,
                                              fontSize: 11.5,
                                              height: 1.3)),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded, color: CreatorOSDesign.muted),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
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

class _CreatorToolSearchDelegate extends SearchDelegate<({String name, String group, String description, int nav, IconData icon})?> {
  final List<({String name, String group, String description, int nav, IconData icon})> items;
  final void Function(({String name, String group, String description, int nav, IconData icon})) onSelected;

  _CreatorToolSearchDelegate({required this.items, required this.onSelected});

  @override List<Widget>? buildActions(BuildContext context) => [if (query.isNotEmpty) IconButton(onPressed: () => query = '', icon: const Icon(Icons.clear))];
  @override Widget? buildLeading(BuildContext context) => IconButton(onPressed: () => close(context, null), icon: const Icon(Icons.arrow_back_rounded));
  @override Widget buildResults(BuildContext context) => _results(context);
  @override Widget buildSuggestions(BuildContext context) => _results(context);

  Widget _results(BuildContext context) {
    final q = query.trim().toLowerCase();
    final filtered = items.where((x) => q.isEmpty || x.name.toLowerCase().contains(q) || x.group.toLowerCase().contains(q) || x.description.toLowerCase().contains(q)).toList();
    if (filtered.isEmpty) return const Center(child: Text('No CreatorOS tool found.'));
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 10),
      itemCount: filtered.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final item = filtered[i];
        return ListTile(
          leading: CircleAvatar(backgroundColor: CreatorOSDesign.violet.withOpacity(.14), child: Icon(item.icon, color: CreatorOSDesign.violet)),
          title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text('${item.group} • ${item.description}'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => onSelected(item),
        );
      },
    );
  }
}