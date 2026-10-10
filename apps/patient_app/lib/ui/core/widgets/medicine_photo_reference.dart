import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/medicine_photo_repository.dart';
import 'package:yakri_patient/domain/models/medicine_photo.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

class MedicinePhotoReference extends StatelessWidget {
  const MedicinePhotoReference({
    required this.name,
    this.productCode,
    this.repository = const AssetMedicinePhotoRepository(),
    super.key,
  });
  final String name;
  final String? productCode;
  final MedicinePhotoRepository repository;
  @override
  Widget build(BuildContext context) => FutureBuilder<MedicinePhotoIndex>(
    future: repository.load(),
    builder: (context, snapshot) {
      final photo = productCode == null ? null : snapshot.data?.byInsuranceCode(productCode!);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (photo != null && photo.imageUrl.isNotEmpty) ...[
            MedicinePhotoImage(url: photo.imageUrl, label: photo.name, height: 100),
            const SizedBox(height: 6),
            Text('공식 보험코드로 연결된 낱알사진', style: Theme.of(context).textTheme.bodySmall),
          ],
          if (photo != null)
            for (final package in photo.packagePhotos) MedicinePackagePhotoCard(photo: package),
          TextButton.icon(
            icon: const Icon(Icons.photo_outlined, size: 18),
            label: const Text('공식 사진 확인'),
            onPressed: YakriButtonHaptics.tap(
              () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) => _PhotoBrowser(name: name, repository: repository),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class MedicinePhotoImage extends StatefulWidget {
  const MedicinePhotoImage({
    required this.url,
    required this.label,
    required this.height,
    super.key,
  });
  final String url, label;
  final double height;
  @override
  State<MedicinePhotoImage> createState() => _MedicinePhotoImageState();
}

class _MedicinePhotoImageState extends State<MedicinePhotoImage> {
  int _attempt = 0;
  Future<void> _retry() async {
    await NetworkImage(widget.url, headers: const {'User-Agent': 'YakRi/1.0'}).evict();
    if (mounted) setState(() => _attempt++);
  }

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    height: widget.height,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: context.palette.surfaceMuted,
      borderRadius: YakriRadius.mdAll,
      border: Border.all(color: context.palette.border),
    ),
    child: widget.url.isEmpty
        ? Center(
            child: Text('제공된 낱알사진 없음', style: TextStyle(color: context.palette.textSecondary)),
          )
        : Image.network(
            widget.url,
            key: ValueKey('${widget.url}:$_attempt'),
            headers: const {'User-Agent': 'YakRi/1.0'},
            fit: BoxFit.contain,
            cacheWidth: 640,
            semanticLabel: '${widget.label} 공식 낱알사진',
            loadingBuilder: (_, child, progress) =>
                progress == null ? child : const Center(child: CircularProgressIndicator()),
            errorBuilder: (_, _, _) => Center(
              child: TextButton.icon(
                onPressed: YakriButtonHaptics.tap(_retry),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('사진 다시 불러오기'),
              ),
            ),
          ),
  );
}

class _PhotoBrowser extends StatefulWidget {
  const _PhotoBrowser({required this.name, required this.repository});
  final String name;
  final MedicinePhotoRepository repository;
  @override
  State<_PhotoBrowser> createState() => _PhotoBrowserState();
}

class _PhotoBrowserState extends State<_PhotoBrowser> {
  late final TextEditingController _controller = TextEditingController(text: widget.name);
  late Future<MedicinePhotoIndex> _future = widget.repository.load();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: (MediaQuery.sizeOf(context).height - MediaQuery.viewInsetsOf(context).bottom) * .8,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('공식 낱알사진 찾기', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    const Text(
                      '이름으로 찾은 별도 사진 자료입니다. 처방전과 제품명·함량·제조사를 직접 대조하세요. 사진만으로 약을 판단하지 마세요.',
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _controller,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: '사진 자료의 제품명 검색',
                        hintText: '제품명 두 글자 이상',
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            FutureBuilder<MedicinePhotoIndex>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return SliverToBoxAdapter(
                    child: Center(
                      child: TextButton(
                        onPressed: YakriButtonHaptics.tap(
                          () => setState(() => _future = widget.repository.load()),
                        ),
                        child: const Text('사진 자료 다시 불러오기'),
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const SliverToBoxAdapter(
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final results = snapshot.data!.search(_controller.text);
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  sliver: SliverList.list(
                    children: [
                      Text(
                        '식품의약품안전처 공식 사진 자료${snapshot.data!.verifiedAt.isEmpty ? '' : ' · ${snapshot.data!.verifiedAt} 확인'}',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: context.palette.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      if (results.isEmpty)
                        const Text('일치하는 사진 자료가 없어요. 이름을 짧게 바꿔 검색해 보세요. 사진 미등록·연결 미확인 품목일 수 있습니다.'),
                      for (final item in results)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.name, style: Theme.of(context).textTheme.titleMedium),
                                Text(item.manufacturer),
                                const SizedBox(height: 12),
                                MedicinePhotoImage(
                                  url: item.imageUrl,
                                  label: item.name,
                                  height: 150,
                                ),
                                for (final package in item.packagePhotos)
                                  MedicinePackagePhotoCard(photo: package),
                                const SizedBox(height: 8),
                                Text(
                                  '품목기준코드 ${item.itemSeq}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (results.length == 50) const Text('최대 50개를 표시했어요. 제품명을 더 입력해 주세요.'),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class MedicinePackagePhotoCard extends StatelessWidget {
  const MedicinePackagePhotoCard({required this.photo, super.key});
  final MedicinePackagePhoto photo;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 12),
      Text('제품 포장 · ${photo.packageLabel}', style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 8),
      SizedBox(
        height: 150,
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.contain,
          child: ClipRect(
            child: SizedBox(
              width: photo.width * photo.crop[2],
              height: photo.height * photo.crop[3],
              child: Stack(
                children: [
                  Positioned(
                    left: -photo.width * photo.crop[0],
                    top: -photo.height * photo.crop[1],
                    width: photo.width.toDouble(),
                    height: photo.height.toDouble(),
                    child: Image.network(
                      photo.imageUrl,
                      fit: BoxFit.fill,
                      semanticLabel: '${photo.packageLabel} 제품 포장 사진',
                      errorBuilder: (_, _, _) =>
                          const Center(child: Icon(Icons.broken_image_outlined)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      TextButton.icon(
        icon: const Icon(Icons.zoom_in, size: 18),
        label: const Text('포장 원본·출처 보기'),
        onPressed: YakriButtonHaptics.tap(
          () => showDialog<void>(
            context: context,
            builder: (context) => Dialog(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(photo.packageLabel, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    InteractiveViewer(
                      child: Image.network(
                        photo.imageUrl,
                        fit: BoxFit.contain,
                        semanticLabel: '${photo.packageLabel} 자르지 않은 포장 원본',
                        errorBuilder: (_, _, _) => const Text('사진을 불러오지 못했어요'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SelectableText('출처: ${photo.sourceUrl}'),
                    Text('자료 확인: ${photo.reviewedAt}'),
                    const Text('포장 디자인과 수량은 변경될 수 있어요. 실제 제품의 표시사항을 확인하세요.'),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: YakriButtonHaptics.tap(() => Navigator.pop(context)),
                        child: const Text('닫기'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
