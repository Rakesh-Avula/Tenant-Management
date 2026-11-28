class MaintenanceDiagnosis {
  final String severity; // Emergency, High, Moderate, Routine
  final String likelyCause;
  final String safetyInstruction;
  final String estimatedCostRange;
  final String estimatedDuration;
  final String specialistType;
  final List<String> recommendedActions;

  const MaintenanceDiagnosis({
    required this.severity,
    required this.likelyCause,
    required this.safetyInstruction,
    required this.estimatedCostRange,
    required this.estimatedDuration,
    required this.specialistType,
    required this.recommendedActions,
  });

  Map<String, dynamic> toMap() {
    return {
      'severity': severity,
      'likelyCause': likelyCause,
      'safetyInstruction': safetyInstruction,
      'estimatedCostRange': estimatedCostRange,
      'estimatedDuration': estimatedDuration,
      'specialistType': specialistType,
      'recommendedActions': recommendedActions,
    };
  }

  factory MaintenanceDiagnosis.fromMap(Map<String, dynamic> map) {
    return MaintenanceDiagnosis(
      severity: map['severity'] ?? 'Routine',
      likelyCause: map['likelyCause'] ?? 'General wear and tear',
      safetyInstruction: map['safetyInstruction'] ?? 'Inspect carefully.',
      estimatedCostRange: map['estimatedCostRange'] ?? '₹300 – ₹800',
      estimatedDuration: map['estimatedDuration'] ?? '30 – 60 mins',
      specialistType: map['specialistType'] ?? 'General Handyman',
      recommendedActions: List<String>.from(map['recommendedActions'] ?? []),
    );
  }

  String formatJobCard({
    required String ticketTitle,
    required String houseName,
    required String flatNumber,
    required String tenantName,
    required String tenantPhone,
  }) {
    return '''
🛠️ TENANTFLOW REPAIR DISPATCH WORK ORDER
──────────────────────────────
📍 Property: $houseName (Flat $flatNumber)
👤 Resident: $tenantName ($tenantPhone)
📌 Issue: $ticketTitle

🔍 AI Diagnosis: $likelyCause
⚠️ Urgency: $severity
👨‍🔧 Required Pro: $specialistType
⏱️ Est. Duration: $estimatedDuration
💰 Benchmark Cost: $estimatedCostRange

⚡ Immediate Safety Action:
$safetyInstruction

📝 Instructions for Technician:
${recommendedActions.map((a) => '• $a').join('\n')}
──────────────────────────────
Generated via TenantFlow AI Smart Maintenance Engine
''';
  }
}

class AIMaintenanceService {
  static MaintenanceDiagnosis diagnose({
    required String title,
    required String description,
    required String category,
  }) {
    final text = '$title $description $category'.toLowerCase();

    // Electrical Emergencies
    if (text.contains('spark') ||
        text.contains('smoke') ||
        text.contains('fire') ||
        text.contains('burnt') ||
        text.contains('shock')) {
      return const MaintenanceDiagnosis(
        severity: 'Emergency',
        likelyCause: 'Electrical short circuit or loose wire arching',
        safetyInstruction:
            '⚠️ Turn OFF the main circuit breaker (MCB) immediately. Do not touch bare wires or switchboards with wet hands.',
        estimatedCostRange: '₹800 – ₹1,800',
        estimatedDuration: '45 – 90 mins',
        specialistType: 'Certified Electrician',
        recommendedActions: [
          'De-energize circuit line at the distribution board',
          'Use multimeter to test for voltage leak and earth continuity',
          'Replace damaged wire leads, socket terminal, or MCB switch',
        ],
      );
    }

    // Plumbing Emergencies (Burst pipe, major overflow)
    if (text.contains('burst') ||
        text.contains('flood') ||
        text.contains('overflow') ||
        text.contains('gushing')) {
      return const MaintenanceDiagnosis(
        severity: 'Emergency',
        likelyCause: 'Main supply pipe rupture or joint seal failure',
        safetyInstruction:
            '🚨 Close the overhead tank control valve or main quarter-turn cock immediately to stop water loss and wall seepage.',
        estimatedCostRange: '₹1,000 – ₹2,500',
        estimatedDuration: '1 – 2 hours',
        specialistType: 'Master Plumber',
        recommendedActions: [
          'Shut off isolation stopcock',
          'Drain remaining water in pipeline',
          'Replace compromised CPVC/UPVC pipe section with coupling union',
        ],
      );
    }

    // Geyser / Water Heater
    if (text.contains('geyser') ||
        text.contains('water heater') ||
        text.contains('hot water')) {
      return const MaintenanceDiagnosis(
        severity: 'High',
        likelyCause: 'Thermostat failure, calcified heating coil, or burnt element',
        safetyInstruction:
            'Unplug geyser power cord and switch off dedicated 16A point. Do not operate without water in tank.',
        estimatedCostRange: '₹650 – ₹1,400',
        estimatedDuration: '45 – 60 mins',
        specialistType: 'Appliance Repair Technician',
        recommendedActions: [
          'Check thermostat continuity with test bulb/meter',
          'Inspect magnesium sacrificial anode rod and heating coil',
          'De-scale tank interior if hard water residue is heavy',
        ],
      );
    }

    // General Plumbing (Taps, Faucets, Showers, Leaks)
    if (text.contains('tap') ||
        text.contains('faucet') ||
        text.contains('leak') ||
        text.contains('drip') ||
        text.contains('flush') ||
        text.contains('plumb')) {
      return const MaintenanceDiagnosis(
        severity: 'Moderate',
        likelyCause: 'Worn ceramic spindle, degraded washer, or loose Teflon joint',
        safetyInstruction:
            'Tighten tap handle gently without forcing. Turn angle valve clockwise under the basin if dripping constantly.',
        estimatedCostRange: '₹300 – ₹600',
        estimatedDuration: '20 – 40 mins',
        specialistType: 'Plumber',
        recommendedActions: [
          'Isolate water supply at the angle cock',
          'Replace 1/2 inch ceramic disc cartridge or rubber O-ring',
          'Apply fresh thread sealant/Teflon tape before reseating',
        ],
      );
    }

    // Clogging / Drain
    if (text.contains('clog') ||
        text.contains('choke') ||
        text.contains('drain') ||
        text.contains('block') ||
        text.contains('sewage')) {
      return const MaintenanceDiagnosis(
        severity: 'High',
        likelyCause: 'Hair/debris accumulation in P-trap or main nahani trap',
        safetyInstruction:
            'Avoid pouring corrosive acid. Pour warm water and avoid using the sink/toilet to prevent backflow.',
        estimatedCostRange: '₹400 – ₹800',
        estimatedDuration: '30 – 60 mins',
        specialistType: 'Plumber / Drain Specialist',
        recommendedActions: [
          'Disassemble and clear the sink bottle trap',
          'Run mechanical drain snake/auger through waste pipe',
          'Flush with bio-enzyme cleaner to clear organic residue',
        ],
      );
    }

    // Air Conditioner / Cooling
    if (text.contains('ac') ||
        text.contains('air condition') ||
        text.contains('cooling') ||
        text.contains('fan')) {
      return const MaintenanceDiagnosis(
        severity: 'Moderate',
        likelyCause: 'Choked air filters, capacitor weakness, or low refrigerant gas',
        safetyInstruction:
            'Turn off AC if outdoor unit compressor is making harsh rattling sounds to protect motor windings.',
        estimatedCostRange: '₹500 – ₹1,500',
        estimatedDuration: '45 – 75 mins',
        specialistType: 'HVAC / AC Technician',
        recommendedActions: [
          'Clean evaporator indoor filters and condenser coil fins',
          'Check running pressure and standing pressure of R32/R410A gas',
          'Test starting and running capacitors (35/50 MFD)',
        ],
      );
    }

    // Seepage / Dampness
    if (text.contains('seep') ||
        text.contains('damp') ||
        text.contains('leakage') ||
        text.contains('wall') ||
        text.contains('ceiling')) {
      return const MaintenanceDiagnosis(
        severity: 'High',
        likelyCause: 'Upper flat bathroom grouting failure or concealed pipe hairline crack',
        safetyInstruction:
            'Move electrical appliances away from damp wall sections. Photograph the stain progression.',
        estimatedCostRange: '₹1,500 – ₹3,500',
        estimatedDuration: '2 – 4 hours',
        specialistType: 'Waterproofing & Civil Mason',
        recommendedActions: [
          'Perform pressure test on concealed pipeline to pinpoint leak',
          'Inspect upper floor tile joints and apply epoxy grout',
          'Apply elastomeric waterproofing primer before repainting',
        ],
      );
    }

    // Locks / Doors / Security
    if (text.contains('lock') ||
        text.contains('door') ||
        text.contains('key') ||
        text.contains('handle')) {
      return const MaintenanceDiagnosis(
        severity: 'High',
        likelyCause: 'Misaligned strike plate or cylinder pin latch jam',
        safetyInstruction:
            'Do not force bent keys. Ensure secondary latch or deadbolt is engaged from inside if applicable.',
        estimatedCostRange: '₹350 – ₹850',
        estimatedDuration: '30 – 45 mins',
        specialistType: 'Locksmith / Carpenter',
        recommendedActions: [
          'Lubricate cylinder with graphite spray or WD-40',
          'Re-align mortise lock latch with brass strike plate on frame',
          'Replace Euro-profile cylinder if tumbler pins are worn',
        ],
      );
    }

    // Default Fallback Diagnosis
    return const MaintenanceDiagnosis(
      severity: 'Routine',
      likelyCause: 'Routine fixture maintenance or wear and tear',
      safetyInstruction:
          'Document issue with photos and avoid unauthorized DIY repairs that may void warranty.',
      estimatedCostRange: '₹300 – ₹700',
      estimatedDuration: '30 – 60 mins',
      specialistType: 'General Handyman',
      recommendedActions: [
        'Inspect mechanical fittings and structural joints',
        'Tighten fasteners and replace worn consumables',
        'Verify operational safety after repair',
      ],
    );
  }
}
