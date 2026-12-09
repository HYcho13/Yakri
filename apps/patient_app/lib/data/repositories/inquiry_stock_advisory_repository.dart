abstract interface class InquiryStockAdvisoryRepository {
  Future<InquiryStockAdvisory?> fetchStockAdvisory(String inquiryId);
}

enum AdvisoryStockStatus { available, zero, unknown }

class AdvisoryStockItem {
  const AdvisoryStockItem(this.name, this.status, this.recordedAt);

  factory AdvisoryStockItem.fromJson(Map<String, dynamic> json) {
    return AdvisoryStockItem(
      json['name'] as String,
      switch (json['stock_status']) {
        'recorded_available' => AdvisoryStockStatus.available,
        'recorded_zero' => AdvisoryStockStatus.zero,
        _ => AdvisoryStockStatus.unknown,
      },
      DateTime.tryParse(json['stock_as_of'] as String? ?? ''),
    );
  }

  final String name;
  final AdvisoryStockStatus status;
  final DateTime? recordedAt;

  AdvisoryStockStatus statusAt(DateTime now) {
    final time = recordedAt;
    if (time == null ||
        time.isAfter(now) ||
        now.difference(time) > const Duration(hours: 6)) {
      return AdvisoryStockStatus.unknown;
    }
    return status;
  }
}

class InquiryStockAdvisory {
  const InquiryStockAdvisory({
    required this.hours,
    required this.hoursConfirmedAt,
    required this.items,
  });

  factory InquiryStockAdvisory.fromJson(Map<String, dynamic> json) {
    return InquiryStockAdvisory(
      hours: json['hours'] as String?,
      hoursConfirmedAt: DateTime.tryParse(
        json['hours_confirmed_at'] as String? ?? '',
      ),
      items: [
        for (final item in json['items'] as List)
          AdvisoryStockItem.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
    );
  }

  final String? hours;
  final DateTime? hoursConfirmedAt;
  final List<AdvisoryStockItem> items;
}
