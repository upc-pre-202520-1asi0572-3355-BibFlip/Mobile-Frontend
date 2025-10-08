class BookingRequest {
  final int clientId;
  final int cubicleId;
  final String bookingDate;
  final List<int> slotIds;

  BookingRequest({
    required this.clientId,
    required this.cubicleId,
    required this.bookingDate,
    required this.slotIds,
  });

  Map<String, dynamic> toJson() {
    return {
      'clientId': clientId,
      'cubicleId': cubicleId,
      'bookingDate': bookingDate,
      'slotIds': slotIds,
    };
  }

  factory BookingRequest.fromJson(Map<String, dynamic> json) {
    return BookingRequest(
      clientId: json['clientId'] ?? 0,
      cubicleId: json['cubicleId'] ?? 0,
      bookingDate: json['bookingDate'] ?? '',
      slotIds: List<int>.from(json['slotIds'] ?? []),
    );
  }

}
