import '../../../core/theme/app_colors.dart';

class GatePass {
  final String id;
  final String visitorName;
  final String mobile;
  final String purpose;
  final String flatNumber;
  final String? tower;
  final String? vehicleNumber;
  final String? hostName;
  final String? guardName;
  final DateTime? entryTime;
  final DateTime? exitTime;
  final DateTime? validUntil;
  final GateStatus status;

  const GatePass({
    required this.id,
    required this.visitorName,
    required this.mobile,
    required this.purpose,
    required this.flatNumber,
    this.tower,
    this.vehicleNumber,
    this.hostName,
    this.guardName,
    this.entryTime,
    this.exitTime,
    this.validUntil,
    required this.status,
  });

  String get displayId => id.startsWith('#') ? id : '#$id';

  String get flatDisplay =>
      tower != null ? '$flatNumber, $tower' : flatNumber;

  static List<GatePass> get samplePasses => [
        GatePass(
          id: 'GP-20240615-001',
          visitorName: 'Amit Sharma',
          mobile: '9876543210',
          purpose: 'Delivery',
          flatNumber: 'A-204',
          tower: 'Tower B',
          vehicleNumber: 'MH-01-AB-1234',
          hostName: 'Mr. Suresh Patil',
          guardName: 'Rajesh Kumar',
          entryTime: DateTime(2024, 6, 15, 10, 30),
          exitTime: null,
          validUntil: DateTime(2024, 6, 15, 14, 30),
          status: GateStatus.approved,
        ),
        GatePass(
          id: 'GP-20240615-002',
          visitorName: 'Priya Patel',
          mobile: '9123456789',
          purpose: 'Visiting',
          flatNumber: 'C-102',
          tower: 'Tower A',
          hostName: 'Mrs. Anjali Desai',
          entryTime: null,
          exitTime: null,
          validUntil: DateTime(2024, 6, 15, 18, 0),
          status: GateStatus.pending,
        ),
        GatePass(
          id: 'GP-20240615-003',
          visitorName: 'Vikram Joshi',
          mobile: '9988776655',
          purpose: 'Cab/Auto',
          flatNumber: 'B-305',
          vehicleNumber: 'GJ-06-XY-7890',
          guardName: 'Rajesh Kumar',
          entryTime: DateTime(2024, 6, 15, 9, 0),
          exitTime: DateTime(2024, 6, 15, 11, 30),
          validUntil: DateTime(2024, 6, 15, 13, 0),
          status: GateStatus.expired,
        ),
        GatePass(
          id: 'GP-20240614-004',
          visitorName: 'Sunita Devi',
          mobile: '9012345678',
          purpose: 'Maintenance',
          flatNumber: 'D-401',
          entryTime: DateTime(2024, 6, 14, 14, 0),
          exitTime: DateTime(2024, 6, 14, 16, 0),
          status: GateStatus.expired,
        ),
        GatePass(
          id: 'GP-20240614-005',
          visitorName: 'Arjun Reddy',
          mobile: '8765432109',
          purpose: 'Visiting',
          flatNumber: 'A-101',
          vehicleNumber: 'TN-09-EF-9012',
          status: GateStatus.denied,
        ),
      ];
}
