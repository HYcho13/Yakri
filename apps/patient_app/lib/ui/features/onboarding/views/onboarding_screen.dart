import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/onboarding_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    required this.repository,
    required this.onCompleted,
    super.key,
  });

  final OnboardingRepository repository;
  final VoidCallback onCompleted;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pages = [
    _OnboardingPageData(
      icon: Icons.route_rounded,
      eyebrow: '헛걸음을 줄이는 시작',
      title: '여러 약국에\n한 번에 문의해요',
      description: '방문 전에 주변 참여 약국으로 조제 상담 가능 여부를 보내고 직접 응답을 확인해요.',
    ),
    _OnboardingPageData(
      icon: Icons.document_scanner_outlined,
      eyebrow: '개인정보는 필요한 만큼만',
      title: '처방전 이미지는\n기기에서만 읽어요',
      description: '확인한 약품 정보만 문의에 사용하며 처방전 원본과 정확한 위치는 약국에 보내지 않아요.',
    ),
    _OnboardingPageData(
      icon: Icons.local_pharmacy_outlined,
      eyebrow: '약사가 직접 확인',
      title: '응답을 비교하고\n직접 선택하세요',
      description: '유효한 응답을 객관적인 거리순으로 보여드려요. 최종 조제 판단은 현장 약사에게 있어요.',
    ),
  ];

  final _controller = PageController();
  var _page = 0;
  var _isCompleting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _complete() async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    try {
      await widget.repository.markCompleted();
    } finally {
      if (mounted) widget.onCompleted();
    }
  }

  Future<void> _next() async {
    if (_page == _pages.length - 1) {
      await _complete();
      return;
    }
    await _controller.nextPage(
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('yakri-onboarding'),
      body: SafeArea(
        child: AdaptiveBody(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const Key('onboarding-skip-button'),
                  onPressed: _isCompleting ? null : _complete,
                  child: const Text('건너뛰기'),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (value) => setState(() => _page = value),
                  itemBuilder: (context, index) => _OnboardingPage(
                    data: _pages[index],
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _pages.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: index == _page ? 26 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: index == _page ? YakriColors.inkNavy : YakriColors.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('onboarding-next-button'),
                onPressed: _isCompleting ? null : _next,
                child: Text(
                  _page == _pages.length - 1 ? 'Yakri 시작하기' : '다음',
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      namesRoute: true,
      label: '${data.eyebrow}. ${data.title}. ${data.description}',
      child: Padding(
        padding: const EdgeInsets.only(top: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [YakriColors.mint, YakriColors.cyan],
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                ),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Icon(data.icon, color: YakriColors.inkNavy, size: 42),
            ),
            const Spacer(),
            Text(
              data.eyebrow,
              style: const TextStyle(
                color: YakriColors.teal,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              data.title,
              style: const TextStyle(
                color: YakriColors.inkNavy,
                fontSize: 32,
                height: 1.22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              data.description,
              style: const TextStyle(
                color: YakriColors.textSecondary,
                fontSize: 16,
                height: 1.55,
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String eyebrow;
  final String title;
  final String description;
}
