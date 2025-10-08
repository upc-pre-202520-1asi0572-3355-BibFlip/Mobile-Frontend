class CubicleResponse {
  final int id;
  final int headquarterId;
  final int cubicleNumber;
  final int seats;
  final String status;
  final String zone;

  CubicleResponse({
    required this.id,
    required this.headquarterId,
    required this.cubicleNumber,
    required this.seats,
    required this.status,
    required this.zone,
  });

  factory CubicleResponse.fromJson(Map<String, dynamic> json) {
    return CubicleResponse(
      id: json['id'],
      headquarterId: json['headquarterId'],
      cubicleNumber: json['cubicleNumber'],
      seats: json['seats'],
      status: json['status'],
      zone: json['zone'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'headquarterId': headquarterId,
      'cubicleNumber': cubicleNumber,
      'seats': seats,
      'status': status,
      'zone': zone,
    };
  }
}