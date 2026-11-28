import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:tennent_management/theme/app_theme.dart';

class UtilityCalculatorScreen extends StatefulWidget {
  final String houseId;
  final String flatId;

  const UtilityCalculatorScreen({
    required this.houseId,
    required this.flatId,
    super.key,
  });

  @override
  State<UtilityCalculatorScreen> createState() =>
      _UtilityCalculatorScreenState();
}

class _UtilityCalculatorScreenState extends State<UtilityCalculatorScreen> {
  bool _isLoading = true;
  bool _isSaving = false;
  String _houseName = 'Prestige Heights';
  String _flatNumber = 'Flat 204';
  double _baseRent = 16000.0;
  String? _tenantId;

  // Meter inputs
  final TextEditingController _prevReadingController =
      TextEditingController(text: '1420');
  final TextEditingController _currReadingController =
      TextEditingController(text: '1685');
  final TextEditingController _ratePerUnitController =
      TextEditingController(text: '8.5');

  // Additional surcharges
  final TextEditingController _waterTankerController =
      TextEditingController(text: '450');
  final TextEditingController _maintenanceController =
      TextEditingController(text: '1200');
  final TextEditingController _generatorDieselController =
      TextEditingController(text: '300');

  String _calculationMode = 'Commercial Sub-Meter Rate (Flat)'; // or Slab-Based

  @override
  void initState() {
    super.initState();
    _loadFlatData();
  }

  @override
  void dispose() {
    _prevReadingController.dispose();
    _currReadingController.dispose();
    _ratePerUnitController.dispose();
    _waterTankerController.dispose();
    _maintenanceController.dispose();
    _generatorDieselController.dispose();
    super.dispose();
  }

  Future<void> _loadFlatData() async {
    setState(() => _isLoading = true);
    try {
      final houseDoc = await FirebaseFirestore.instance
          .collection('houses')
          .doc(widget.houseId)
          .get();
      if (houseDoc.exists) {
        _houseName = houseDoc.data()?['name'] ?? _houseName;
      }

      final flatDoc = await FirebaseFirestore.instance
          .collection('houses')
          .doc(widget.houseId)
          .collection('flats')
          .doc(widget.flatId)
          .get();

      if (flatDoc.exists) {
        final data = flatDoc.data()!;
        _flatNumber = 'Flat ${data['flatNumber'] ?? '204'}';
        _tenantId = data['tenantId'];
        final rawRent = data['rent'];
        _baseRent = (rawRent is num)
            ? rawRent.toDouble()
            : double.tryParse(rawRent.toString()) ?? 16000.0;

        // If previous utility readings exist
        if (data['lastMeterReading'] != null) {
          _prevReadingController.text =
              data['lastMeterReading'].toString();
          final nextEst = (data['lastMeterReading'] as num) + 240;
          _currReadingController.text = nextEst.toString();
        }
      }
    } catch (e) {
      debugPrint('Error loading utility flat data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  double get _prevReading =>
      double.tryParse(_prevReadingController.text.trim()) ?? 0.0;

  double get _currReading =>
      double.tryParse(_currReadingController.text.trim()) ?? 0.0;

  double get _unitsConsumed =>
      (_currReading >= _prevReading) ? (_currReading - _prevReading) : 0.0;

  double get _electricityBill {
    if (_calculationMode == 'State DISCOM Telescopic Slab') {
      // Slab 1: 0-100 units @ 4.0, Slab 2: 101-200 @ 6.5, Slab 3: >200 @ 8.5
      double u = _unitsConsumed;
      double cost = 0.0;
      if (u > 200) {
        cost += (u - 200) * 8.5;
        u = 200;
      }
      if (u > 100) {
        cost += (u - 100) * 6.5;
        u = 100;
      }
      cost += u * 4.0;
      return cost;
    } else {
      final rate = double.tryParse(_ratePerUnitController.text.trim()) ?? 8.5;
      return _unitsConsumed * rate;
    }
  }

  double get _waterShare =>
      double.tryParse(_waterTankerController.text.trim()) ?? 0.0;

  double get _maintenanceShare =>
      double.tryParse(_maintenanceController.text.trim()) ?? 0.0;

  double get _generatorShare =>
      double.tryParse(_generatorDieselController.text.trim()) ?? 0.0;

  double get _totalUtilities =>
      _electricityBill + _waterShare + _maintenanceShare + _generatorShare;

  double get _totalDue => _baseRent + _totalUtilities;

  void _generateWhatsAppInvoice() {
    final text = '''
⚡ *MONTHLY UTILITY & RENT BILL* ⚡
Property : $_houseName, $_flatNumber
Month    : Current Billing Cycle

------------------------------------------
ELECTRICITY SUB-METER BREAKDOWN:
• Previous Reading : ${_prevReading.toStringAsFixed(0)} kWh
• Current Reading  : ${_currReading.toStringAsFixed(0)} kWh
• Net Units Consumed: ${_unitsConsumed.toStringAsFixed(0)} Units
• Electricity Cost : ₹${_electricityBill.toStringAsFixed(0)}

ADDITIONAL UTILITY SURCHARGES:
• Water Tanker Share : ₹${_waterShare.toStringAsFixed(0)}
• Building Maintenance: ₹${_maintenanceShare.toStringAsFixed(0)}
• Generator Backup    : ₹${_generatorShare.toStringAsFixed(0)}
------------------------------------------
TOTAL UTILITIES    : ₹${_totalUtilities.toStringAsFixed(0)}
BASE FLAT RENT     : ₹${_baseRent.toStringAsFixed(0)}
------------------------------------------
*TOTAL PAYABLE*    : *₹${_totalDue.toStringAsFixed(0)}*
------------------------------------------
Please pay securely via TenantFlow UPI portal. Thank you!''';

    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: const [
            Icon(Icons.check_circle_rounded, color: Colors.white),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Complete itemized utility bill copied for WhatsApp!',
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pushInvoiceToRent() async {
    setState(() => _isSaving = true);
    try {
      // 1. Update flat with latest reading
      await FirebaseFirestore.instance
          .collection('houses')
          .doc(widget.houseId)
          .collection('flats')
          .doc(widget.flatId)
          .update({
        'lastMeterReading': _currReading,
        'lastUtilityBill': _totalUtilities,
      });

      // 2. Add pending payment request to tenant if tenant assigned
      if (_tenantId != null && _tenantId!.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('tenants')
            .doc(_tenantId)
            .collection('payments')
            .add({
          'month': 'Rent + Utilities (Sub-Meter ${_unitsConsumed.toInt()} Units)',
          'amount': _totalDue.round(),
          'baseRent': _baseRent,
          'utilityAmount': _totalUtilities,
          'unitsConsumed': _unitsConsumed,
          'status': 'Pending',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: const [
                Icon(Icons.check_circle_rounded, color: AppColors.accentTeal),
                SizedBox(width: 10),
                Text('Invoice Generated!'),
              ],
            ),
            content: Text(
              'A payment request of ₹${_totalDue.toStringAsFixed(0)} (Base Rent: ₹${_baseRent.toStringAsFixed(0)} + Utilities: ₹${_totalUtilities.toStringAsFixed(0)}) has been dispatched to the tenant portal.',
              style: const TextStyle(fontSize: 14),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _generateWhatsAppInvoice();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.send_rounded, size: 16),
                label: const Text('Send WhatsApp Bill'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to publish invoice: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/manage-flats/${widget.houseId}');
            }
          },
        ),
        title: const Text('Sub-Meter Utility & Tariff Calculator'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.border, height: 1),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: ListView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  children: [
                    // Summary Banner
                    _buildSummaryCard(),
                    const SizedBox(height: 24),

                    // Meter Reading Inputs Card
                    _buildMeterReadingCard(),
                    const SizedBox(height: 20),

                    // Additional Utility Surcharges Card
                    _buildSurchargesCard(),
                    const SizedBox(height: 28),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _generateWhatsAppInvoice,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: const BorderSide(color: Color(0xFF25D366)),
                              foregroundColor: const Color(0xFF16A34A),
                            ),
                            icon: const Icon(Icons.chat_rounded, size: 18),
                            label: const Text(
                              'WhatsApp Invoice',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isSaving ? null : _pushInvoiceToRent,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded, size: 18),
                            label: Text(
                              _isSaving
                                  ? 'Publishing...'
                                  : 'Push Bill to Tenant (₹${_totalDue.toStringAsFixed(0)})',
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF334155)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.bolt_rounded,
                        color: Color(0xFFFBBF24), size: 14),
                    SizedBox(width: 6),
                    Text(
                      'Automated Sub-Meter Governance',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF34D399)),
                ),
                child: Text(
                  '${_unitsConsumed.toStringAsFixed(0)} Units Consumed',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF34D399),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            '$_houseName • $_flatNumber',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Calculates transparent electricity & shared water tanker surcharge.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 12,
            ),
          ),
          const Divider(color: Colors.white24, height: 26),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Base Rent',
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.7))),
                    const SizedBox(height: 4),
                    Text(
                      '₹${_baseRent.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Utility Surcharges',
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.7))),
                    const SizedBox(height: 4),
                    Text(
                      '+ ₹${_totalUtilities.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFBBF24),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Due Invoice',
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.7))),
                    const SizedBox(height: 4),
                    Text(
                      '₹${_totalDue.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF34D399),
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMeterReadingCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.speed_rounded,
                      color: AppColors.accentAmber, size: 20),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Electricity Sub-Meter Readings',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _prevReadingController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Previous Reading (kWh)',
                      helperText: 'From last bill',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (val) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _currReadingController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Current Reading (kWh)',
                      helperText: 'From sub-meter dial',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (val) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _calculationMode,
                    decoration: InputDecoration(
                      labelText: 'Tariff Model',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: [
                      'Commercial Sub-Meter Rate (Flat)',
                      'State DISCOM Telescopic Slab',
                    ]
                        .map((m) => DropdownMenuItem(
                              value: m,
                              child: Text(m, style: const TextStyle(fontSize: 12)),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _calculationMode = val);
                    },
                  ),
                ),
                if (_calculationMode ==
                    'Commercial Sub-Meter Rate (Flat)') ...[
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _ratePerUnitController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Rate per Unit (₹/kWh)',
                        prefixText: '₹ ',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onChanged: (val) => setState(() {}),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Calculated Consumption: ${_unitsConsumed.toStringAsFixed(0)} units',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF166534),
                    ),
                  ),
                  Text(
                    'Electricity Due: ₹${_electricityBill.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF15803D),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSurchargesCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCCFBF1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.water_drop_rounded,
                      color: AppColors.accentTeal, size: 20),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Shared Water, Generator & Maintenance',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _waterTankerController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Water Tanker Share',
                      prefixText: '₹ ',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (val) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _maintenanceController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Building Maintenance',
                      prefixText: '₹ ',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (val) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _generatorDieselController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Generator Surcharge',
                      prefixText: '₹ ',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (val) => setState(() {}),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
