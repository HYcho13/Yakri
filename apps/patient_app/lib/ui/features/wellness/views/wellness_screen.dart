import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';

enum _Collection { all, exam, skin }

class WellnessScreen extends StatefulWidget {
  const WellnessScreen({required this.onSearchPrescription, super.key});

  final VoidCallback onSearchPrescription;

  @override
  State<WellnessScreen> createState() => _WellnessScreenState();
}

class _WellnessScreenState extends State<WellnessScreen> {
  _Collection _selected = _Collection.all;

  @override
  Widget build(BuildContext context) {
    final en = context.l10n.localeName.startsWith('en');
    final theme = Theme.of(context);
    final title = en ? 'Wellness products' : '생활케어 상품';
    final labels = en ? ['All', 'Exam season', 'Skin care'] : ['전체', '수험생', '피부케어'];
    return Scaffold(
      appBar: YakriAppBar(context: context, title: Text(title)),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 20),
            children: [
              Text(title, style: theme.textTheme.headlineLarge),
              const SizedBox(height: 8),
              Text(en ? 'Explore food and skin care labels.' : '공부 중 챙길 식품과 일상 피부케어 제품을 살펴보세요.'),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: 2,
                  child: Image.asset(
                    'assets/images/wellness-products.webp',
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final collection in _Collection.values)
                    ChoiceChip(
                      label: Text(labels[collection.index]),
                      selected: collection == _selected,
                      onSelected: (_) => setState(() => _selected = collection),
                    ),
                ],
              ),
              if (_selected != _Collection.skin)
                _CollectionSection(
                  title: labels[_Collection.exam.index],
                  entries: en
                      ? const [
                          ('Energy gels', 'Check serving size, sugars and caffeine.'),
                          ('Drinks and snacks', 'Check ingredients, nutrition and allergens.'),
                          ('Functional foods', 'Check the label and intake precautions.'),
                        ]
                      : const [
                          ('에너지젤', '한 포의 양, 당류와 카페인 표시를 확인해요.'),
                          ('음료와 간식', '영양정보와 원재료, 알레르기 표시를 비교해요.'),
                          ('건강기능식품', '건강기능식품 표시와 섭취 시 주의사항을 확인해요.'),
                        ],
                ),
              if (_selected != _Collection.exam) ...[
                _CollectionSection(
                  title: labels[_Collection.skin.index],
                  entries: en
                      ? const [
                          ('Moisturizing and cleansing', 'Check intended use and ingredients.'),
                          ('Sun protection', 'Check the stated protection ratings and directions.'),
                          ('Dermocosmetics', 'Check ingredients and application areas.'),
                        ]
                      : const [
                          ('보습·세정', '제품의 용도와 전성분, 사용 시 주의사항을 확인해요.'),
                          ('자외선 차단', '표시된 차단 지수와 사용 방법을 확인해요.'),
                          ('더모코스메틱', '화장품의 전성분과 사용 부위를 확인해요.'),
                        ],
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    icon: const Icon(Icons.search),
                    onPressed: widget.onSearchPrescription,
                    label: Text(en ? 'Search for a prescribed medicine' : '처방받은 약 찾아보기'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CollectionSection extends StatelessWidget {
  const _CollectionSection({required this.title, required this.entries});

  final String title;
  final List<(String, String)> entries;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        for (final (name, detail) in entries)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(title: Text(name), subtitle: Text(detail)),
          ),
      ],
    ),
  );
}
