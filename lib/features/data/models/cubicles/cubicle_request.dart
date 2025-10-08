class CubicleRequest {
  final int headquarterId;
  final int cubicleNumber;
  final int seats;
  final String status;
  final String zone;

  CubicleRequest({
    required this.headquarterId,
    required this.cubicleNumber,
    required this.seats,
    required this.status,
    required this.zone,
  });

  Map<String, dynamic> toJson() {
    return {
      'headquarterId': headquarterId,
      'cubicleNumber': cubicleNumber,
      'seats': seats,
      'status': status,
      'zone': zone,
    };
  }
}