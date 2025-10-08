class BookingResponse {
  final int id;
  final int clientId;
  final int cubicleNumber;
  final int headquarterId;
  final int cubicleId;
  final String bookingDate;
  final String bookingSlots;

  BookingResponse({
    required this.id,
    required this.clientId,
    required this.cubicleNumber,
    required this.headquarterId,
    required this.cubicleId,
    required this.bookingDate,
    required this.bookingSlots,
  });
  factory BookingResponse.fromJson(Map<String, dynamic> json) {
    return BookingResponse(
      id: json['id'] ?? 0,
      clientId: json['clientId'] ?? 0,
      cubicleNumber: json['cubicleNumber'] ?? 0,
      headquarterId: json['headquarterId'] ?? 0,
      cubicleId: json['cubicleId'] ?? 0,
      bookingDate: json['bookingDate'] ?? '',
      bookingSlots: json['bookingSlots'] ?? '',
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'clientId': clientId,
      'cubicleNumber': cubicleNumber,
      'headquarterId': headquarterId,
      'cubicleId': cubicleId,
      'bookingDate': bookingDate,
      'bookingSlots': bookingSlots,
    };
  }

}