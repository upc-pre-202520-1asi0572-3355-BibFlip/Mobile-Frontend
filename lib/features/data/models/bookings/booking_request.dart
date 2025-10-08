class BookingRequest {
  final int userId;
  final int cubicleId;
  final String bookingDate;
  final List<int> slotIds;

  BookingRequest({
    required this.userId,
    required this.cubicleId,
    required this.bookingDate,
    required this.slotIds,
  });

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'cubicleId': cubicleId,
      'bookingDate': bookingDate,
      'slotIds': slotIds,
    };
  }

  factory BookingRequest.fromJson(Map<String, dynamic> json) {
    return BookingRequest(
      userId: json['userId'] ?? 0,
      cubicleId: json['cubicleId'] ?? 0,
      bookingDate: json['bookingDate'] ?? '',
      slotIds: List<int>.from(json['slotIds'] ?? []),
    );
  }

}
