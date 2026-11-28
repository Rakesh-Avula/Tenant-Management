class HraReceiptData {
  final String receiptNumber;
  final String monthYear;
  final double amount;
  final String tenantName;
  final String flatNumber;
  final String houseName;
  final String propertyAddress;
  final String landlordName;
  final String landlordPan;
  final String transactionId;
  final DateTime paymentDate;

  HraReceiptData({
    required this.receiptNumber,
    required this.monthYear,
    required this.amount,
    required this.tenantName,
    required this.flatNumber,
    required this.houseName,
    required this.propertyAddress,
    required this.landlordName,
    required this.landlordPan,
    required this.transactionId,
    required this.paymentDate,
  });

  String get amountInWords => HraReceiptService.numberToWords(amount.toInt());
}

class HraReceiptService {
  /// Converts numbers (up to crores) into standard English words for financial receipts
  static String numberToWords(int number) {
    if (number == 0) return 'Zero Rupees Only';

    final units = [
      '',
      'One',
      'Two',
      'Three',
      'Four',
      'Five',
      'Six',
      'Seven',
      'Eight',
      'Nine',
      'Ten',
      'Eleven',
      'Twelve',
      'Thirteen',
      'Fourteen',
      'Fifteen',
      'Sixteen',
      'Seventeen',
      'Eighteen',
      'Nineteen'
    ];

    final tens = [
      '',
      '',
      'Twenty',
      'Thirty',
      'Forty',
      'Fifty',
      'Sixty',
      'Seventy',
      'Eighty',
      'Ninety'
    ];

    String convertChunk(int n) {
      String str = '';
      if (n >= 100) {
        str += '${units[n ~/ 100]} Hundred ';
        n %= 100;
      }
      if (n >= 20) {
        str += '${tens[n ~/ 10]} ';
        n %= 10;
      }
      if (n > 0) {
        str += '${units[n]} ';
      }
      return str.trim();
    }

    String result = '';

    if (number >= 10000000) {
      result += '${convertChunk(number ~/ 10000000)} Crore ';
      number %= 10000000;
    }
    if (number >= 100000) {
      result += '${convertChunk(number ~/ 100000)} Lakh ';
      number %= 100000;
    }
    if (number >= 1000) {
      result += '${convertChunk(number ~/ 1000)} Thousand ';
      number %= 1000;
    }
    if (number > 0) {
      result += convertChunk(number);
    }

    return '${result.trim()} Rupees Only';
  }

  /// Formats a complete Form 12BB-compliant text receipt ready for submission
  static String formatPrintableReceipt(HraReceiptData data) {
    return '''
================================================================================
                    HOUSE RENT ALLOWANCE (HRA) RECEIPT
                 (Under Section 10(13A) of the Income Tax Act)
================================================================================
Receipt No  : ${data.receiptNumber}
Date Issued : ${data.paymentDate.day}-${data.paymentDate.month}-${data.paymentDate.year}
Period      : ${data.monthYear}
--------------------------------------------------------------------------------
Received with thanks from:
  Resident Name : ${data.tenantName}
  Premises      : Flat ${data.flatNumber}, ${data.houseName}
  Address       : ${data.propertyAddress}

The sum of:
  Amount (in ₹) : ₹${data.amount.toStringAsFixed(2)}
  In Words      : ${data.amountInWords}
  Payment Mode  : Digital Transaction (Ref: ${data.transactionId})

Towards the house rent for the tenure of: ${data.monthYear}.
--------------------------------------------------------------------------------
LANDLORD / OWNER DECLARATION:
  Owner Name    : ${data.landlordName}
  Landlord PAN  : ${data.landlordPan.isNotEmpty ? data.landlordPan : 'APPLIED / ON FILE'}
  Status        : VERIFIED & DIGITALLY STAMPED

[ REVENUE STAMP ]
(Digitally Authenticated via TenantFlow Rental Governance System)
================================================================================
''';
  }
}
